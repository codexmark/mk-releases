import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pipewire
import "SettingsSchema.js" as Schema
import "Folhas.js" as Folhas
import "ThemePalettes.js" as Palettes

// Ajustes (Super + ,): uma folha inteira no meio da tela, não um painel da
// ilha. À esquerda, as páginas agrupadas por assunto (como o Hub do Ryoku),
// com o número da folha no lugar do selo; em cima delas, uma busca que acha
// qualquer opção. À direita, a página: linhas desenhadas a partir do
// SettingsSchema.js, que mudam o Mk na hora. No canto, o carimbo da folha.
PanelWindow {
    id: win

    property bool active: true
    readonly property bool open: active && Mare.mode === "settings"

    readonly property string page: Mare.settingsPage
    property string query: ""
    property string flashKey: ""
    readonly property var results: Schema.search(query, Settings.get("keybinds"), Settings.values, Settings.caps)
    // As linhas desta página que aparecem agora (veja quando/precisa no esquema).
    readonly property var shownRows: Schema.pageRows(page, Settings.values, Settings.caps)
    readonly property var pageInfo: Schema.pageName(page)
    readonly property var allPages: Schema.groups.reduce((a, g) => a.concat(g.items), [])

    // O arquivo das páginas com conteúdo próprio vem do esquema (Schema.groups, `file`).
    readonly property string pageFile: Schema.pageFile(page)

    // Detalhes da máquina para a página Sobre (scripts/mare-about).
    property var about: ({})

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    // A tela inteira, também atrás da ilha (veja Mare.ignoreZone).
    exclusionMode: ExclusionMode.Normal
    exclusiveZone: Mare.ignoreZone
    color: "transparent"
    visible: open || sheet.opacity > 0
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "mare-settings"
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    BackgroundEffect.blurRegion: Theme.blur && sheet.opacity > 0 ? glassRegion : null

    Region {
        id: glassRegion
        item: sheet
        radius: sheet.radius
    }

    // A busca da ilha pediu um ajuste: a folha desta tela vai até ele.
    Connections {
        target: Mare
        function onSettingsFlashChanged() {
            if (Mare.settingsFlash === "" || !win.active)
                return;
            win.go(Mare.settingsPage, Mare.settingsFlash);
            Mare.settingsFlash = "";
        }
    }

    function go(key, rowKey) {
        Mare.settingsPage = key;
        flashKey = rowKey || "";
        query = "";
        search.text = "";
        scroller.contentY = 0;
        if (flashKey !== "")
            flashTimer.restart();
    }

    function format(row, v) {
        switch (row.unit) {
        case "%": return Math.round(v * 100) + "%";
        case "px": return v + " px";
        case "ms": return v + " ms";
        case "/s": return v + "/s";
        case "s": return v + " s";
        case "K": return v + " K";
        case "h": return v + "h";
        case "min": return v === 0 ? "nunca" : v + " min";
        default: return (v > 0 ? "+" : "") + Number(v).toFixed(1).replace(".", ",");
        }
    }

    // A janela só existe enquanto os Ajustes estão abertos (Monitor.qml, um
    // LazyLoader): ela pode nascer já aberta, então o que se faz ao abrir vale
    // também ao nascer, e um ajuste pedido pela busca antes de ela existir
    // (Mare.settingsFlash) é atendido aqui.
    function opened() {
        search.forceActiveFocus();
        if (page === "sobre")
            aboutProc.running = true;
        if (page === "atualizacoes" && (!Updates.info || Date.now() / 1000 - Updates.info.checked > 600))
            Updates.check();
        if (Mare.settingsFlash !== "" && active) {
            go(Mare.settingsPage, Mare.settingsFlash);
            Mare.settingsFlash = "";
        }
    }
    onOpenChanged: {
        if (open)
            opened();
    }
    Component.onCompleted: {
        if (open)
            opened();
    }
    onPageChanged: {
        Settings.dismiss();
        if (page === "sobre")
            aboutProc.running = true;
        if (page === "atualizacoes" && (!Updates.info || Date.now() / 1000 - Updates.info.checked > 600))
            Updates.check();
    }

    Timer {
        id: flashTimer
        interval: 1400
        onTriggered: win.flashKey = ""
    }

    Process {
        id: aboutProc
        command: ["bash", Quickshell.shellPath("scripts/mare-about")]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    win.about = JSON.parse(text);
                } catch (e) {}
            }
        }
    }

    // Fundo escurecido: clicar fora da folha fecha. Um TapHandler não para o
    // clique no item de cima, então este recebe também os cliques dados dentro
    // da folha: só fecha se o ponto estiver fora dela.
    Rectangle {
        anchors.fill: parent
        color: Theme.ground
        opacity: win.open ? (Theme.glass ? 0.28 : 0.55) : 0

        Behavior on opacity {
            NumberAnimation { duration: Motion.base }
        }

        TapHandler {
            onTapped: (point, button) => {
                const p = point.position;
                const inside = p.x >= sheet.x && p.x <= sheet.x + sheet.width
                    && p.y >= sheet.y && p.y <= sheet.y + sheet.height;
                if (!inside)
                    Mare.close();
            }
        }
    }

    // ── controles ──────────────────────────────────────────────────────

    // ── a folha ────────────────────────────────────────────────────────

    Rectangle {
        id: sheet

        width: Math.min(1060, win.width - (win.width < 1400 ? 60 : 120))
        height: Math.min(700, win.height - (win.height < 800 ? 60 : 140))
        x: (win.width - width) / 2
        y: (win.height - height) / 2 + (win.open ? 0 : 14)
        color: Theme.surface
        radius: Theme.glass ? 14 : 0
        gradient: Theme.glass ? glassFinish : null
        property Gradient glassFinish: Gradient {
            GradientStop { position: 0; color: Theme.panelTop }
            GradientStop { position: 1; color: Theme.panelBottom }
        }
        border.width: 1
        border.color: Theme.glass ? Theme.glassEdge : Theme.line
        opacity: win.open ? 1 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: win.open ? Motion.enter : Motion.exit
                easing.type: Easing.BezierSpline
                easing.bezierCurve: win.open ? Motion.enterCurve : Motion.exitCurve
            }
        }
        Behavior on y {
            NumberAnimation {
                duration: win.open ? Motion.enter : Motion.exit
                easing.type: Easing.BezierSpline
                easing.bezierCurve: win.open ? Motion.enterCurve : Motion.exitCurve
            }
        }

        Keys.onEscapePressed: {
            if (win.query !== "") {
                search.text = "";
            } else {
                Mare.close();
            }
        }

        Image {
            anchors.fill: parent
            anchors.margins: Theme.glass ? 8 : 0
            source: Qt.resolvedUrl("assets/grain.png")
            fillMode: Image.Tile
            opacity: 0.05
            smooth: false
        }

        // Marca de cobre no alto, como nos painéis.
        Rectangle {
            x: 26
            y: -1
            width: 28
            height: 2
            visible: !Theme.glass
            color: Theme.copper
        }

        Rectangle {
            anchors.top: parent.top
            anchors.horizontalCenter: parent.horizontalCenter
            width: parent.width * 0.72
            height: 1
            visible: Theme.glass
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: "transparent" }
                GradientStop { position: 0.45; color: Theme.alpha(Theme.copper, 0.58) }
                GradientStop { position: 1; color: "transparent" }
            }
        }

        // ── trilho: busca e páginas ──
        Item {
            id: rail
            width: 250
            height: parent.height

            Rectangle {
                anchors.right: parent.right
                width: 1
                height: parent.height
                color: Theme.hairline
            }

            Column {
                id: railTop
                x: 26
                y: 26
                width: parent.width - 52
                spacing: Theme.spaceXs

                Row {
                    spacing: Theme.space

                    Image {
                        id: brand
                        source: Qt.resolvedUrl("assets/mark.svg")
                        sourceSize.height: 26
                    }
                    Text {
                        anchors.bottom: brand.bottom
                        anchors.bottomMargin: 2
                        text: "ajustes"
                        color: Theme.textDim
                        font.family: Theme.serif
                        font.pixelSize: Theme.fsSubtitle
                        font.italic: true
                        font.weight: Font.Light
                    }
                }

                Item { width: 1; height: 14 }

                // Busca: acha páginas, opções e atalhos.
                Item {
                    width: parent.width
                    height: 30

                    TextInput {
                        id: search
                        anchors.fill: parent
                        anchors.bottomMargin: 6
                        verticalAlignment: TextInput.AlignVCenter
                        color: Theme.text
                        selectionColor: Theme.copper
                        font.family: Theme.sans
                        font.pixelSize: Theme.fsLead
                        cursorDelegate: Rectangle {
                            width: 2
                            color: Theme.copper
                            visible: search.activeFocus
                        }
                        onTextChanged: win.query = text
                        Keys.onReturnPressed: {
                            if (win.results.length > 0)
                                win.go(win.results[0].page, win.results[0].key);
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: search.text === ""
                            text: "buscar um ajuste…"
                            color: Theme.textFaint
                            font.family: Theme.serif
                            font.pixelSize: Theme.fsLead
                            font.italic: true
                        }
                    }

                    Rectangle {
                        anchors.bottom: parent.bottom
                        width: parent.width
                        height: 1
                        color: search.activeFocus ? Theme.line : Theme.hairline
                    }
                }

                Item { width: 1; height: 10 }
            }

            // As páginas rolam quando a tela é baixa; o caminho do arquivo fica embaixo.
            Flickable {
                x: 26
                y: railTop.y + railTop.height
                width: parent.width - 52
                height: parent.height - y - 52
                clip: true
                contentHeight: railItems.implicitHeight
                boundsBehavior: Flickable.StopAtBounds

            Column {
                id: railItems
                width: parent.width
                spacing: Theme.spaceXs

                // Resultados da busca.
                Repeater {
                    model: win.query !== "" ? win.results : []

                    Item {
                        id: hit
                        required property var modelData
                        required property int index
                        width: parent.width
                        height: 44

                        Rectangle {
                            anchors.fill: parent
                            color: hitHover.hovered || hit.index === 0 ? Theme.wash : "transparent"
                        }

                        Column {
                            x: 10
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - 20
                            spacing: 3

                            Text {
                                width: parent.width
                                text: hit.modelData.label
                                color: Theme.text
                                font.family: Theme.sans
                                font.pixelSize: Theme.fsText
                                elide: Text.ElideRight
                            }
                            Text {
                                width: parent.width
                                text: hit.modelData.where
                                color: Theme.textFaint
                                font.family: Theme.mono
                                font.pixelSize: Theme.fsLabel
                                elide: Text.ElideRight
                            }
                        }

                        HoverHandler {
                            id: hitHover
                            cursorShape: Qt.PointingHandCursor
                        }
                        TapHandler {
                            onTapped: win.go(hit.modelData.page, hit.modelData.key)
                        }
                    }
                }

                Text {
                    visible: win.query !== "" && win.results.length === 0
                    text: "nada com esse nome"
                    color: Theme.textFaint
                    font.family: Theme.serif
                    font.pixelSize: Theme.fsLead
                    font.italic: true
                }

                // Páginas, por grupo.
                Repeater {
                    model: win.query === "" ? Schema.groups : []

                    Column {
                        id: group
                        required property var modelData
                        width: parent.width
                        spacing: 0

                        Text {
                            topPadding: 12
                            bottomPadding: 6
                            text: group.modelData.name
                            color: Theme.textFaint
                            font.family: Theme.mono
                            font.pixelSize: Theme.fsLabel
                            font.letterSpacing: 1.8
                        }

                        Repeater {
                            model: group.modelData.items

                            Item {
                                id: entry
                                required property var modelData
                                readonly property bool current: win.page === modelData.key
                                width: group.width
                                height: 32

                                Rectangle {
                                    anchors.fill: parent
                                    color: entry.current || entryHover.hovered ? Theme.wash : "transparent"
                                }

                                Rectangle {
                                    visible: entry.current
                                    width: 2
                                    height: parent.height
                                    color: Theme.copper
                                }

                                Row {
                                    x: 12
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: Theme.spaceLg

                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: entry.modelData.num
                                        color: entry.current ? Theme.copper : Theme.textFaint
                                        font.family: Theme.mono
                                        font.pixelSize: Theme.fsMeta
                                    }
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: entry.modelData.name
                                        color: entry.current ? Theme.text : Theme.textSoft
                                        font.family: Theme.sans
                                        font.pixelSize: Theme.fsText
                                    }
                                }

                                HoverHandler {
                                    id: entryHover
                                    cursorShape: Qt.PointingHandCursor
                                }
                                TapHandler {
                                    onTapped: win.go(entry.modelData.key, "")
                                }
                            }
                        }
                    }
                }
            }
            }

            Text {
                x: 26
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 22
                width: parent.width - 52
                text: Settings.jsonPath.replace(Quickshell.env("HOME"), "~")
                color: Theme.textFaint
                font.family: Theme.mono
                font.pixelSize: Theme.fsLabel
                elide: Text.ElideMiddle
            }
        }

        // ── a página ──
        Flickable {
            id: scroller
            anchors.left: rail.right
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 54
            clip: true
            contentHeight: body.implicitHeight + 60
            boundsBehavior: Flickable.StopAtBounds

            ColumnLayout {
                id: body
                x: 40
                y: 30
                width: scroller.width - 80
                spacing: 0

                PanelHeader {
                    Layout.fillWidth: true
                    index: win.pageInfo ? win.pageInfo.num : ""
                    title: win.pageInfo ? win.pageInfo.name : ""
                    meta: Schema.groupOf(win.page).toLowerCase()
                }

                Text {
                    Layout.fillWidth: true
                    Layout.topMargin: 8
                    Layout.bottomMargin: 10
                    text: Schema.blurbs[win.page] || ""
                    wrapMode: Text.WordWrap
                    color: Theme.textDim
                    font.family: Theme.serif
                    font.pixelSize: Theme.fsGlyph
                    font.italic: true
                    font.weight: Font.Light
                }

                // Um ajuste que não pegou, ou o ajustes.json ilegível.
                RowLayout {
                    visible: Settings.lastError !== ""
                    Layout.fillWidth: true
                    Layout.bottomMargin: 6
                    spacing: Theme.spaceLg

                    Text {
                        Layout.fillWidth: true
                        text: Settings.lastError
                        elide: Text.ElideRight
                        color: Theme.copper
                        font.family: Theme.sans
                        font.pixelSize: Theme.fsBody
                    }
                    PillButton {
                        visible: Settings.broken
                        text: "começar do zero"
                        onClicked: Settings.startFresh()
                    }
                }

                // Atualizações: o resumo, a lista e os botões, antes das opções.
                ColumnLayout {
                    visible: win.page === "atualizacoes"
                    Layout.fillWidth: true
                    Layout.topMargin: 8
                    spacing: Theme.space

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theme.space2xl

                        Text {
                            text: Updates.checking && !Updates.info ? "…" : Updates.count > 0 ? String(Updates.count)
                                : Updates.error !== "" ? "—" : "em dia"
                            color: Updates.count > 0 ? Theme.copper : Theme.text
                            font.family: Theme.serif
                            font.pixelSize: Theme.fsJumbo
                            font.weight: Font.Light
                        }

                        ColumnLayout {
                            spacing: 3
                            Layout.alignment: Qt.AlignVCenter

                            Text {
                                text: Updates.checking ? "procurando…"
                                    : Updates.count === 0 && Updates.error !== "" ? "não deu para procurar"
                                    : Updates.count === 0 ? "nada para atualizar"
                                    : Updates.count === 1 ? "atualização esperando" : "atualizações esperando"
                                color: Theme.textSoft
                                font.family: Theme.serif
                                font.pixelSize: Theme.fsTitle
                                font.italic: true
                            }
                            Text {
                                text: Updates.ago()
                                color: Theme.textFaint
                                font.family: Theme.mono
                                font.pixelSize: Theme.fsMeta
                            }
                        }

                        Item { Layout.fillWidth: true }

                        PillButton {
                            text: Updates.checking ? "procurando…" : "procurar agora"
                            onClicked: Updates.check()
                        }
                        PillButton {
                            visible: Updates.count > 0
                            primary: true
                            text: "atualizar tudo"
                            onClicked: {
                                Updates.run();
                                Mare.close();
                            }
                        }
                    }

                    Text {
                        visible: Updates.error !== ""
                        Layout.fillWidth: true
                        text: Updates.error
                        wrapMode: Text.WordWrap
                        color: Theme.copper
                        font.family: Theme.mono
                        font.pixelSize: Theme.fsSmall
                    }

                    // A última rodada, o registro e o que chega com o Mk novo.
                    SettingsUpdatesLast {}

                    // Mk, sistema e AUR, cada um numa linha.
                    GridLayout {
                        Layout.fillWidth: true
                        Layout.topMargin: 6
                        columns: 3
                        columnSpacing: 24

                        Repeater {
                            model: [
                                ["mk", !Updates.info ? "—" : Updates.mkAvailable ? "nova versão " + Updates.info.mk.latest
                                    : Updates.info.mk.channel === "" ? "sem canal (" + (Updates.info.mk.version || "dev") + ")"
                                    : "em dia · " + Updates.info.mk.version],
                                ["sistema", Updates.info ? Updates.systemCount + " pacotes" : "—"],
                                ["aur", Updates.info ? Updates.aurCount + " pacotes" : "—"
                                    + (Updates.migrations > 0 ? " · " + Updates.migrations + " ajustes do Mk" : "")]
                            ]

                            ColumnLayout {
                                required property var modelData
                                Layout.fillWidth: true
                                Layout.preferredWidth: 1
                                spacing: Theme.spaceXs

                                Rectangle {
                                    Layout.fillWidth: true
                                    implicitHeight: 1
                                    color: Theme.hairline
                                }
                                Text {
                                    Layout.topMargin: 6
                                    text: modelData[0]
                                    color: Theme.textFaint
                                    font.family: Theme.mono
                                    font.pixelSize: Theme.fsLabel
                                    font.capitalization: Font.AllUppercase
                                    font.letterSpacing: 1.6
                                }
                                Text {
                                    Layout.fillWidth: true
                                    text: modelData[1]
                                    color: Theme.text
                                    font.family: Theme.mono
                                    font.pixelSize: Theme.fsBody
                                    elide: Text.ElideRight
                                }
                            }
                        }
                    }

                    // Os pacotes, os primeiros 12.
                    Repeater {
                        model: Updates.info ? Updates.info.system.concat(Updates.info.aur).slice(0, 12) : []

                        RowLayout {
                            required property var modelData
                            Layout.fillWidth: true
                            spacing: Theme.spaceLg

                            Text {
                                Layout.preferredWidth: 220
                                text: modelData.name
                                color: Theme.textSoft
                                font.family: Theme.mono
                                font.pixelSize: Theme.fsSmall
                                elide: Text.ElideRight
                            }
                            Text {
                                Layout.fillWidth: true
                                text: modelData.from + "  →  " + modelData.to
                                color: Theme.textFaint
                                font.family: Theme.mono
                                font.pixelSize: Theme.fsSmall
                                elide: Text.ElideMiddle
                            }
                        }
                    }

                    Text {
                        visible: Updates.info !== null && Updates.systemCount + Updates.aurCount > 12
                        text: "… e mais " + (Updates.systemCount + Updates.aurCount - 12)
                        color: Theme.textFaint
                        font.family: Theme.mono
                        font.pixelSize: Theme.fsSmall
                    }
                }

                // Som: por onde sai e por onde entra.
                Repeater {
                    model: win.page === "som" ? [
                        { title: "SAÍDA", sink: true },
                        { title: "ENTRADA", sink: false }
                    ] : []

                    ColumnLayout {
                        id: devices
                        required property var modelData
                        readonly property var nodes: Pipewire.nodes.values.filter(n => n.audio && !n.isStream && n.isSink === devices.modelData.sink)
                        readonly property var current: devices.modelData.sink ? Pipewire.defaultAudioSink : Pipewire.defaultAudioSource
                        Layout.fillWidth: true
                        spacing: 0

                        PwObjectTracker {
                            objects: devices.nodes
                        }

                        Text {
                            Layout.topMargin: 18
                            Layout.bottomMargin: 4
                            text: devices.modelData.title
                            color: Theme.textFaint
                            font.family: Theme.mono
                            font.pixelSize: Theme.fsLabel
                            font.letterSpacing: 1.8
                        }

                        Text {
                            visible: devices.nodes.length === 0
                            text: "nenhum aparelho"
                            color: Theme.textDim
                            font.family: Theme.serif
                            font.pixelSize: Theme.fsLead
                            font.italic: true
                        }

                        Repeater {
                            model: devices.nodes

                            Item {
                                id: dev
                                required property var modelData
                                readonly property bool active: devices.current === modelData
                                Layout.fillWidth: true
                                implicitHeight: 44

                                Rectangle {
                                    anchors.fill: parent
                                    color: dev.active || devHover.hovered ? Theme.wash : "transparent"
                                }
                                Rectangle {
                                    visible: dev.active
                                    width: 2
                                    height: parent.height
                                    color: Theme.copper
                                }
                                Text {
                                    x: 14
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: parent.width - 120
                                    text: dev.modelData.description || dev.modelData.nickname || dev.modelData.name
                                    color: dev.active ? Theme.text : Theme.textSoft
                                    font.family: Theme.sans
                                    font.pixelSize: Theme.fsText
                                    elide: Text.ElideRight
                                }
                                Text {
                                    anchors.right: parent.right
                                    anchors.rightMargin: 12
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: dev.active ? "em uso" : ""
                                    color: Theme.copper
                                    font.family: Theme.mono
                                    font.pixelSize: Theme.fsMeta
                                    font.capitalization: Font.AllUppercase
                                    font.letterSpacing: 1.2
                                }
                                HoverHandler {
                                    id: devHover
                                    cursorShape: Qt.PointingHandCursor
                                }
                                TapHandler {
                                    onTapped: {
                                        if (devices.modelData.sink)
                                            Pipewire.preferredDefaultAudioSink = dev.modelData;
                                        else
                                            Pipewire.preferredDefaultAudioSource = dev.modelData;
                                    }
                                }
                            }
                        }
                    }
                }

                // Notificações: o não perturbe (o mesmo do Super + Shift + N).
                RowLayout {
                    visible: win.page === "notificacoes"
                    Layout.fillWidth: true
                    Layout.topMargin: 14
                    spacing: Theme.space2xl

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: Theme.spaceXs

                        Text {
                            text: "Não perturbe"
                            color: Theme.text
                            font.family: Theme.sans
                            font.pixelSize: Theme.fsLead
                        }
                        Text {
                            text: Notifs.dnd ? "Os avisos vão direto para a lista, sem descer da ilha" : "Os avisos descem da ilha"
                            color: Theme.textDim
                            font.family: Theme.sans
                            font.pixelSize: Theme.fsBody
                        }
                    }

                    MkToggle {
                        checked: Notifs.dnd
                        onToggled: v => Notifs.dnd = v
                    }
                }

                // Linhas da página. Todas existem; as que não fazem sentido agora
                // ficam invisíveis (o modelo não muda, então nada é refeito ao
                // arrastar um slider).
                Repeater {
                    model: Schema.pageRows(win.page)

                    ColumnLayout {
                        id: line
                        required property var modelData
                        required property int index
                        readonly property int place: win.shownRows.findIndex(r => r.key === modelData.key)
                        readonly property bool firstOfGroup: place === 0 || (place > 0 && win.shownRows[place - 1].group !== modelData.group)
                        readonly property var value: Settings.get(modelData.key)
                        readonly property bool themeChoice: modelData.page === "tema"

                        visible: place >= 0
                        Layout.fillWidth: true
                        spacing: 0

                        Text {
                            visible: line.firstOfGroup
                            Layout.topMargin: 18
                            Layout.bottomMargin: 4
                            text: line.modelData.group
                            color: Theme.textFaint
                            font.family: Theme.mono
                            font.pixelSize: Theme.fsLabel
                            font.letterSpacing: 1.8
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 1
                            color: Theme.hairline
                        }

                        Item {
                            Layout.fillWidth: true
                            implicitHeight: 62

                            Rectangle {
                                anchors.fill: parent
                                anchors.leftMargin: -12
                                anchors.rightMargin: -12
                                color: Theme.copper
                                opacity: win.flashKey === line.modelData.key ? 0.12 : 0

                                Behavior on opacity {
                                    NumberAnimation { duration: Motion.slow }
                                }
                            }

                            Column {
                                anchors.left: parent.left
                                anchors.right: control.left
                                anchors.rightMargin: line.themeChoice ? 0 : 24
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: Theme.spaceXs

                                Row {
                                    spacing: Theme.spaceMd

                                    Text {
                                        text: line.modelData.label
                                        color: Theme.text
                                        font.family: Theme.sans
                                        font.pixelSize: Theme.fsLead
                                    }
                                    // Mudado em relação à fábrica.
                                    Rectangle {
                                        visible: !Settings.isDefault(line.modelData.key)
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: 5
                                        height: 5
                                        radius: Theme.radius
                                        color: Theme.copper
                                    }
                                }
                                Text {
                                    width: parent.width
                                    text: line.modelData.desc
                                    color: Theme.textDim
                                    font.family: Theme.sans
                                    font.pixelSize: Theme.fsBody
                                    wrapMode: Text.WordWrap
                                }
                            }

                            Item {
                                id: control
                                visible: !line.themeChoice
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                width: line.themeChoice ? 0 : line.modelData.ctl === "switch" ? 36
                                    : line.modelData.ctl === "slider" ? 280 : choiceRow.implicitWidth
                                height: 28

                                MkToggle {
                                    visible: line.modelData.ctl === "switch"
                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    checked: line.value === true
                                    onToggled: v => Settings.set(line.modelData.key, v)
                                }

                                MkSlider {
                                    visible: line.modelData.ctl === "slider"
                                    anchors.fill: parent
                                    from: line.modelData.min ?? 0
                                    to: line.modelData.max ?? 1
                                    step: line.modelData.step ?? 0.1
                                    value: Number(line.value)
                                    label: line.modelData.ctl === "slider" ? win.format(line.modelData, Number(line.value)) : ""
                                    onMoved: v => Settings.set(line.modelData.key, v)
                                }

                                Row {
                                    id: choiceRow
                                    visible: line.modelData.ctl === "choice"
                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: Theme.spaceSm

                                    Repeater {
                                        model: !line.themeChoice && line.modelData.ctl === "choice" ? line.modelData.options : []

                                        PillButton {
                                            required property var modelData
                                            text: modelData.label
                                            selected: line.value === modelData.v
                                            visible: Schema.optionShown(line.modelData, modelData, Settings.values, Settings.caps)
                                            onClicked: Settings.set(line.modelData.key, modelData.v)
                                        }
                                    }
                                }
                            }
                        }

                        Flow {
                            visible: line.themeChoice
                            Layout.fillWidth: true
                            Layout.bottomMargin: 8
                            spacing: 7

                            Repeater {
                                model: line.themeChoice ? line.modelData.options : []

                                PillButton {
                                    required property var modelData
                                    text: modelData.label
                                    glassSelection: true
                                    swatch: line.modelData.key === "theme.palette"
                                        ? Palettes.palette(modelData.v).colors[4] : "transparent"
                                    selected: line.value === modelData.v
                                    onClicked: Settings.set(line.modelData.key, modelData.v)
                                }
                            }
                        }
                    }
                }

                // Energia: o aviso da placa que não acorda.
                SettingsSleepBlock {
                    visible: win.page === "energia"
                    Layout.fillWidth: true
                }

                // Páginas com conteúdo próprio (um arquivo cada). Recebem a largura
                // da folha; a altura é a que o conteúdo pedir.
                Loader {
                    id: pageLoader
                    Layout.fillWidth: true
                    active: win.open && win.pageFile !== ""
                    visible: active
                    source: active ? Qt.resolvedUrl(win.pageFile + ".qml") : ""
                }
                // A linha que a busca pediu, para as páginas que sabem destacá-la.
                Binding {
                    target: pageLoader.item
                    property: "flashKey"
                    value: win.flashKey
                    when: pageLoader.item !== null && pageLoader.item.flashKey !== undefined
                }

                // Extras de algumas páginas.
                RowLayout {
                    visible: win.page === "fundo"
                    Layout.topMargin: 20
                    spacing: Theme.spaceMd

                    PillButton {
                        text: "escolher papel de parede"
                        onClicked: Mare.open("wallpaper")
                    }
                    PillButton {
                        visible: Wallpaper.current !== ""
                        text: "só a folha, sem imagem"
                        onClicked: Wallpaper.set("")
                    }
                }

                // O histórico da busca (History.qml): apagar sem desligar.
                RowLayout {
                    visible: win.page === "ilha" && History.on
                    Layout.topMargin: 14
                    spacing: Theme.spaceLg
                    PillButton {
                        text: "apagar o histórico da busca"
                        enabled: History.size > 0
                        onClicked: History.clear()
                    }
                    Text {
                        text: History.size > 0 ? History.size + (History.size === 1 ? " item lembrado" : " itens lembrados") : "nada lembrado"
                        color: Theme.textDim
                        font.family: Theme.mono
                        font.pixelSize: Theme.fsSmall
                    }
                }

                // A folha ε: os apps (classes de janela) que vão para ela.
                // Escolhe-se entre os abertos agora; clicar num escolhido tira.
                ColumnLayout {
                    id: custom
                    visible: win.page === "janelas" && Settings.get("workspaces.profiles")
                    Layout.fillWidth: true
                    Layout.topMargin: 22
                    spacing: Theme.space

                    readonly property var mine: Folhas.cleanClasses(Settings.get("workspaces.custom"))
                    readonly property var running: ToplevelManager.toplevels.values
                        .map(t => t.appId)
                        .filter((a, i, all) => Folhas.validClass(a) && all.indexOf(a) === i && custom.mine.indexOf(a) < 0)
                        .sort()

                    Text {
                        text: "FOLHA ε · PERSONALIZADO"
                        color: Theme.textFaint
                        font.family: Theme.mono
                        font.pixelSize: Theme.fsLabel
                        font.letterSpacing: 1.8
                    }
                    Text {
                        Layout.fillWidth: true
                        text: custom.mine.length > 0 ? "Estes apps abrem na ε. Clique num para tirar."
                            : "Nenhum app vai para a ε ainda. Escolha entre os que estão abertos agora."
                        color: Theme.textDim
                        font.family: Theme.sans
                        font.pixelSize: Theme.fsBody
                        wrapMode: Text.Wrap
                    }
                    Flow {
                        Layout.fillWidth: true
                        visible: custom.mine.length > 0
                        spacing: Theme.spaceMd
                        Repeater {
                            model: custom.mine
                            PillButton {
                                required property string modelData
                                text: modelData + "  ×"
                                selected: true
                                onClicked: Settings.set("workspaces.custom", custom.mine.filter(c => c !== modelData))
                            }
                        }
                    }
                    Text {
                        visible: custom.running.length > 0
                        text: "ABERTOS AGORA"
                        color: Theme.textFaint
                        font.family: Theme.mono
                        font.pixelSize: Theme.fsLabel
                        font.letterSpacing: 1.8
                        topPadding: 6
                    }
                    Flow {
                        Layout.fillWidth: true
                        spacing: Theme.spaceMd
                        Repeater {
                            model: custom.running
                            PillButton {
                                required property string modelData
                                text: "+ " + modelData
                                onClicked: Settings.set("workspaces.custom", custom.mine.concat([modelData]))
                            }
                        }
                    }
                }

                // As extensões locais (Extensions.qml): o que foi achado em
                // ~/.config/mk/extensoes, ligar e desligar, e o motivo de
                // quem não carrega. Nada roda sem ser ligado aqui.
                ColumnLayout {
                    id: exts
                    visible: win.page === "sobre"
                    Layout.fillWidth: true
                    Layout.topMargin: 22
                    spacing: Theme.space

                    Text {
                        text: "EXTENSÕES"
                        color: Theme.textFaint
                        font.family: Theme.mono
                        font.pixelSize: Theme.fsLabel
                        font.letterSpacing: 1.8
                    }
                    Text {
                        Layout.fillWidth: true
                        wrapMode: Text.Wrap
                        color: Theme.textDim
                        font.family: Theme.sans
                        font.pixelSize: Theme.fsBody
                        text: (Extensions.safe ? "Sessão segura (MK_SEM_EXTENSOES=1): nenhuma extensão roda agora. " : "")
                            + "Ficam em " + Extensions.dir.replace(Quickshell.env("HOME"), "~")
                            + ". As de busca são só dados; um painel roda dentro do Maré, com os seus privilégios: ligue só o que você confia."
                    }
                    Repeater {
                        model: Extensions.found

                        RowLayout {
                            id: extRow
                            required property var modelData
                            readonly property bool on: Extensions.enabled.indexOf(modelData.id) >= 0
                            readonly property string failure: Extensions.failed[modelData.id] || ""
                            Layout.fillWidth: true
                            spacing: Theme.spaceLg

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: Theme.spaceHair
                                Text {
                                    Layout.fillWidth: true
                                    text: (extRow.modelData.nome || extRow.modelData.id)
                                        + (extRow.modelData.ext ? "  ·  " + extRow.modelData.ext.tipo + " " + extRow.modelData.ext.versao : "")
                                    // O manifesto é texto de fora: puro, sem marcação.
                                    textFormat: Text.PlainText
                                    color: Theme.text
                                    font.family: Theme.sans
                                    font.pixelSize: Theme.fsText
                                    elide: Text.ElideRight
                                }
                                Text {
                                    Layout.fillWidth: true
                                    wrapMode: Text.Wrap
                                    text: !extRow.modelData.ok ? "não carrega: " + extRow.modelData.erros.join("; ")
                                        : extRow.failure !== "" ? "desligada nesta sessão: " + extRow.failure
                                        : extRow.modelData.ext.descricao || extRow.modelData.id
                                    textFormat: Text.PlainText
                                    color: !extRow.modelData.ok || extRow.failure !== "" ? Theme.copper : Theme.textDim
                                    font.family: Theme.sans
                                    font.pixelSize: Theme.fsSmall
                                }
                            }
                            PillButton {
                                visible: extRow.modelData.ok
                                text: extRow.on ? "desligar" : "ligar"
                                selected: extRow.on
                                onClicked: Extensions.setEnabled(extRow.modelData.id, !extRow.on)
                            }
                        }
                    }
                    PillButton {
                        text: "procurar de novo"
                        onClicked: Extensions.rescan()
                    }
                }

                // Sobre.
                GridLayout {
                    visible: win.page === "sobre"
                    Layout.fillWidth: true
                    Layout.topMargin: 18
                    columns: 2
                    rowSpacing: 0
                    columnSpacing: 24

                    Repeater {
                        model: win.page === "sobre" ? [
                            ["máquina", win.about.host],
                            ["processador", win.about.cpu],
                            ["memória", win.about.mem],
                            ["sistema", win.about.kernel],
                            ["ligado há", win.about.uptime],
                            ["hyprland", win.about.hyprland],
                            ["quickshell", win.about.quickshell],
                            ["ajustes", Settings.jsonPath.replace(Quickshell.env("HOME"), "~")],
                            ["janelas", Settings.luaPath.replace(Quickshell.env("HOME"), "~")]
                        ] : []

                        ColumnLayout {
                            id: fact
                            required property var modelData
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            spacing: Theme.spaceXs

                            Rectangle {
                                Layout.fillWidth: true
                                implicitHeight: 1
                                color: Theme.hairline
                            }
                            Text {
                                Layout.topMargin: 8
                                text: fact.modelData[0]
                                color: Theme.textFaint
                                font.family: Theme.mono
                                font.pixelSize: Theme.fsLabel
                                font.capitalization: Font.AllUppercase
                                font.letterSpacing: 1.6
                            }
                            Text {
                                Layout.fillWidth: true
                                Layout.bottomMargin: 12
                                text: fact.modelData[1] || "—"
                                color: Theme.text
                                font.family: Theme.mono
                                font.pixelSize: Theme.fsBody
                                elide: Text.ElideMiddle
                            }
                        }
                    }
                }

                // Sobre: o passeio de boas-vindas, de novo.
                PillButton {
                    visible: win.page === "sobre"
                    Layout.topMargin: 20
                    text: "ver as boas-vindas de novo"
                    onClicked: {
                        Mare.close();
                        Welcome.open();
                    }
                }

                PillButton {
                    visible: Schema.pageRows(win.page).some(r => !Settings.isDefault(r.key))
                    Layout.topMargin: 24
                    text: "voltar ao padrão desta página"
                    onClicked: Settings.reset(win.page)
                }
            }
        }

        // ── carimbo da folha ──
        Item {
            anchors.left: rail.right
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: 54

            Rectangle {
                width: parent.width
                height: 1
                color: Theme.hairline
            }

            Row {
                anchors.right: parent.right
                anchors.rightMargin: 40
                anchors.verticalCenter: parent.verticalCenter
                spacing: 28

                Repeater {
                    model: [
                        ["projeto", "Mk"],
                        ["folha", (win.pageInfo ? win.pageInfo.num : "--") + " / " + String(win.allPages.length).padStart(2, "0")],
                        ["assunto", win.pageInfo ? win.pageInfo.name.toLowerCase() : ""],
                        ["fechar", "esc"]
                    ]

                    Column {
                        required property var modelData
                        spacing: 3

                        Text {
                            text: modelData[0]
                            color: Theme.textFaint
                            font.family: Theme.mono
                            font.pixelSize: Theme.fsTiny
                            font.capitalization: Font.AllUppercase
                            font.letterSpacing: 1.6
                        }
                        Text {
                            text: modelData[1]
                            color: modelData[0] === "projeto" ? Theme.copper : Theme.textSoft
                            font.family: Theme.mono
                            font.pixelSize: Theme.fsSmall
                        }
                    }
                }
            }
        }
    }
}
