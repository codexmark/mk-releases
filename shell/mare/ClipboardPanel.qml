import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

// Histórico da área de transferência (cliphist). Digite para filtrar,
// ↑/↓ escolhe, Enter copia de volta, Del apaga o item, Esc fecha.
Item {
    id: panel

    readonly property int rows: 8
    property var entries: []
    property string query: ""
    property int sel: 0
    property bool armedWipe: false
    property string copiedId: ""
    property string operationError: ""
    readonly property bool busy: copier.running || copyFeedback.running || deleter.running || wiper.running || lister.running

    readonly property var results: matching(entries, query, rows)

    implicitWidth: 620
    implicitHeight: 18 + 46 + 10 + Math.max(1, results.length) * 42 + 10 + 34 + 18

    onQueryChanged: sel = 0
    Connections {
        target: Motion
        function onDecorativeChanged() {
            if (!Motion.decorative && copyFeedback.running) {
                copyFeedback.stop();
                if (Mare.mode === "clipboard")
                    Mare.close();
            }
        }
    }
    Component.onCompleted: {
        load();
        input.forceActiveFocus();
    }

    function load() {
        lister.running = true;
    }

    // --- puro: início ---
    // Daqui até "puro: fim" nada toca no painel nem no cliphist: são funções de
    // texto para lista e de lista para lista, testadas fora do shell com node
    // (tests/js/ClipboardPanel.test.mjs).
    // cliphist list: "<id>\t<prévia>"; imagens vêm como [[ binary data ... ]]
    function parsed(text) {
        return text.split("\n").filter(l => l.indexOf("\t") > 0).map(l => {
            const tab = l.indexOf("\t");
            const raw = l.substring(tab + 1);
            const img = raw.match(/^\[\[ binary data .*?(png|jpe?g|webp|gif|bmp)\s*(\d+x\d+)?/i);
            return {
                line: l,
                id: l.substring(0, tab),
                text: img ? "imagem " + img[1] + (img[2] ? " " + img[2].replace("x", "×") : "") : raw.replace(/\s+/g, " ").trim(),
                image: img !== null
            };
        });
    }

    // Os itens que têm o texto procurado (sem diferenciar maiúsculas), até `max`.
    function matching(list, wanted, max) {
        const q = wanted.trim().toLowerCase();
        const found = q === "" ? list : list.filter(e => e.text.toLowerCase().indexOf(q) >= 0);
        return found.slice(0, max);
    }
    // --- puro: fim ---

    function parse(text) {
        entries = parsed(text);
    }

    function copy(index) {
        const e = results[index];
        if (busy || !e || !/^\d+$/.test(e.id))
            return;
        operationError = "";
        armedWipe = false;
        copier.entryId = e.id;
        copier.running = true;
    }

    function remove(entry) {
        if (busy || !entry)
            return;
        operationError = "";
        armedWipe = false;
        deleter.entryLine = entry.line;
        deleter.running = true;
    }

    function wipe() {
        if (busy || entries.length === 0)
            return;
        operationError = "";
        if (!armedWipe) {
            armedWipe = true;
            disarm.restart();
            return;
        }
        armedWipe = false;
        wiper.running = true;
    }

    Timer {
        id: disarm
        interval: 5000
        onTriggered: panel.armedWipe = false
    }

    Process {
        id: lister
        command: ["cliphist", "list"]
        stdout: StdioCollector {
            onStreamFinished: panel.parse(text)
        }
    }

    Timer {
        id: copyFeedback
        interval: Motion.base
        onTriggered: if (Mare.mode === "clipboard") Mare.close()
    }

    Process {
        id: copier
        property string entryId: ""
        command: ["bash", "-o", "pipefail", "-c", "cliphist decode \"$1\" | wl-copy", "bash", entryId]
        onExited: code => {
            if (Mare.mode !== "clipboard")
                return;
            if (code !== 0) {
                panel.operationError = "Falha ao copiar";
                return;
            }
            if (Motion.decorative) {
                panel.copiedId = entryId;
                copyFeedback.start();
            } else {
                Mare.close();
            }
        }
    }

    // cliphist delete lê a linha exata pela entrada padrão.
    Process {
        id: deleter
        property string entryLine: ""
        command: ["sh", "-c", "printf '%s\\n' \"$1\" | cliphist delete", "sh", deleter.entryLine]
        onExited: code => {
            if (code !== 0)
                panel.operationError = "Falha ao apagar o item";
            panel.load();
        }
    }

    Process {
        id: wiper
        command: ["cliphist", "wipe"]
        onExited: code => {
            if (code !== 0)
                panel.operationError = "Falha ao limpar o histórico";
            panel.load();
        }
    }

    ColumnLayout {
        x: 18
        y: 18
        width: parent.width - 36
        spacing: Theme.space

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 46
            radius: Theme.radiusSmall
            color: Theme.surfaceLow
            border.width: 1
            border.color: Theme.line

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 14
                anchors.rightMargin: 14
                spacing: Theme.space

                Text {
                    text: "󰅌"
                    color: Theme.textDim
                    font.family: Theme.mono
                    font.pixelSize: Theme.fsTitle
                }

                TextInput {
                    id: input
                    Layout.fillWidth: true
                    color: Theme.text
                    selectionColor: Projects.accent
                    font.family: Theme.sans
                    font.pixelSize: Theme.fsTitle
                    clip: true
                    onTextChanged: panel.query = text

                    Text {
                        visible: input.text === ""
                        text: "Buscar no que você copiou"
                        color: Theme.textFaint
                        font: input.font
                    }

                    Keys.onPressed: event => {
                        if (event.key === Qt.Key_Down || event.key === Qt.Key_Tab) {
                            panel.sel = Math.min(panel.sel + 1, panel.results.length - 1);
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Up || event.key === Qt.Key_Backtab) {
                            panel.sel = Math.max(panel.sel - 1, 0);
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                            panel.copy(panel.sel);
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Delete) {
                            if (!event.isAutoRepeat) {
                                if (event.modifiers & Qt.ControlModifier)
                                    panel.wipe();
                                else
                                    panel.remove(panel.results[panel.sel]);
                            }
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Escape) {
                            Mare.close();
                            event.accepted = true;
                        }
                    }
                }
            }
        }

        Repeater {
            model: panel.results

            Rectangle {
                id: row
                required property var modelData
                required property int index
                Layout.fillWidth: true
                implicitHeight: 40
                radius: Theme.radiusSmall
                color: index === panel.sel ? Theme.raised : "transparent"

                Behavior on color {
                    ColorAnimation { duration: Motion.fast }
                }

                MkBubble {
                    anchors.fill: parent
                    anchors.margins: 1
                    opacity: panel.copiedId === row.modelData.id ? 0.44 : 0
                    scale: panel.copiedId === row.modelData.id ? 1 : 0.82
                    visible: opacity > 0
                    Behavior on opacity { NumberAnimation { duration: Motion.fast } }
                    Behavior on scale {
                        NumberAnimation { duration: Motion.base; easing.type: Easing.OutBack }
                    }
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: erase.width + Theme.space
                    spacing: Theme.spaceLg

                    Text {
                        text: row.modelData.image ? "󰋩" : "󰦨"
                        color: row.index === panel.sel ? Projects.accent : Theme.textDim
                        font.family: Theme.mono
                        font.pixelSize: Theme.fsLead
                    }

                    Text {
                        text: row.modelData.text
                        color: Theme.text
                        font.family: row.modelData.image ? Theme.sans : Theme.mono
                        font.pixelSize: Theme.fsText
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    anchors.rightMargin: erase.width
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onPositionChanged: panel.sel = row.index
                    onClicked: panel.copy(row.index)
                }

                Item {
                    id: erase
                    anchors.right: parent.right
                    width: 40
                    height: parent.height

                    MkBubble {
                        anchors.centerIn: parent
                        width: 26
                        height: width
                        tint: Theme.alert
                        opacity: hold.pressed ? 0.7 : 0
                        scale: Motion.decorative && !hold.pressed ? 0.6 : 1
                        visible: opacity > 0
                        Behavior on opacity {
                            enabled: Motion.decorative
                            NumberAnimation { duration: hold.pressed ? hold.pressAndHoldInterval : Motion.fast }
                        }
                        Behavior on scale {
                            enabled: Motion.decorative
                            NumberAnimation { duration: hold.pressed ? hold.pressAndHoldInterval : Motion.fast }
                        }
                    }

                    Text {
                        anchors.centerIn: parent
                        text: "×"
                        color: hold.containsMouse ? Theme.alert : Theme.textFaint
                        font.family: Theme.sans
                        font.pixelSize: Theme.fsLead
                    }

                    MouseArea {
                        id: hold
                        anchors.fill: parent
                        hoverEnabled: true
                        enabled: !panel.busy
                        cursorShape: Qt.PointingHandCursor
                        pressAndHoldInterval: 650
                        onPressed: panel.sel = row.index
                        onPressAndHold: panel.remove(row.modelData)
                    }
                }
            }
        }

        Text {
            visible: panel.results.length === 0
            text: panel.entries.length === 0 ? "Nada copiado ainda." : "Nada encontrado para \"" + panel.query + "\""
            color: Theme.textDim
            font.family: Theme.sans
            font.pixelSize: Theme.fsText
            Layout.leftMargin: 12
            Layout.preferredHeight: 42
            verticalAlignment: Text.AlignVCenter
        }

        RowLayout {
            Layout.fillWidth: true

            Text {
                text: panel.operationError || (panel.copiedId !== "" ? "Copiado" :
                    panel.armedWipe ? "Deslize ou confirme · Ctrl+Del" :
                    panel.entries.length + " itens · Enter copia · Del ou segure × para apagar")
                color: Theme.textFaint
                font.family: Theme.mono
                font.pixelSize: Theme.fsSmall
                Layout.fillWidth: true
            }

            Rectangle {
                id: confirmTrack
                visible: panel.armedWipe
                Layout.preferredWidth: 100
                Layout.preferredHeight: 28
                radius: Theme.radiusPill
                color: Theme.surfaceLow
                border.width: 1
                border.color: Theme.line

                readonly property real travel: width - handle.width - 4

                Text {
                    anchors.centerIn: parent
                    text: "›   ›   ›"
                    color: Theme.textDim
                    font.family: Theme.mono
                    font.pixelSize: Theme.fsBody
                }

                MkBubble {
                    id: handle
                    x: 2 + confirmTrack.travel * confirmDrag.progress
                    anchors.verticalCenter: parent.verticalCenter
                    width: 24
                    height: width
                    tint: Theme.alert
                    Behavior on x {
                        enabled: Motion.decorative && !confirmDrag.pressed
                        NumberAnimation { duration: Motion.fast; easing.type: Easing.OutCubic }
                    }
                }

                MouseArea {
                    id: confirmDrag
                    anchors.fill: parent
                    enabled: panel.armedWipe && !panel.busy
                    cursorShape: Qt.PointingHandCursor
                    preventStealing: true
                    property real start: 0
                    property real progress: 0

                    onPressed: mouse => {
                        if (mouse.x > handle.width + handle.x) {
                            mouse.accepted = false;
                            return;
                        }
                        start = mouse.x;
                        disarm.stop();
                    }
                    onPositionChanged: mouse => {
                        if (pressed)
                            progress = Math.max(0, Math.min(1, (mouse.x - start) / confirmTrack.travel));
                    }
                    onReleased: mouse => {
                        if (panel.armedWipe && progress >= 0.9 && mouse.y >= 0 && mouse.y <= height)
                            panel.wipe();
                        else if (panel.armedWipe)
                            disarm.restart();
                        progress = 0;
                    }
                    onCanceled: {
                        progress = 0;
                        if (panel.armedWipe)
                            disarm.restart();
                    }
                }
            }

            PillButton {
                enabled: !panel.busy && panel.entries.length > 0
                text: panel.armedWipe ? "confirmar" : "limpar tudo"
                selected: panel.armedWipe
                onClicked: panel.wipe()
            }
        }
    }
}
