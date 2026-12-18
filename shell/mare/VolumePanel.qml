import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import Quickshell.Services.Pipewire

// Volume da saída padrão: arraste na barra, clique no ícone para silenciar.
Item {
    id: panel

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property bool ready: sink !== null && sink.audio !== null
    readonly property real volume: ready ? sink.audio.volume : 0

    readonly property bool muted: ready && sink.audio.muted
    readonly property real ratio: Math.max(0, Math.min(1, volume))

    // O que está tocando agora, app por app (os fluxos de saída do PipeWire).
    readonly property var streams: Pipewire.nodes.values.filter(n => n.isStream && n.isSink && n.audio)

    PwObjectTracker {
        objects: panel.streams
    }

    implicitWidth: 380
    implicitHeight: 72 + (streams.length > 0 ? 14 + streams.length * 40 : 0)

    function setVolume(value) {
        if (ready)
            sink.audio.volume = Math.max(0, Math.min(1, value));
    }

    function stepVolume(delta) {
        setVolume(volume + delta);
        if (Motion.decorative) {
            stepMotion.stop();
            stepMotion.from = delta > 0 ? Theme.spaceXs : -Theme.spaceXs;
            stepMotion.start();
        }
    }

    function toggleMute() {
        if (ready)
            sink.audio.muted = !muted;
    }

    // Volume de cada app.
    Column {
        x: 22
        y: 72
        width: parent.width - 44
        visible: panel.streams.length > 0

        Rectangle {
            width: parent.width
            height: 1
            color: Theme.hairline
        }
        Item { width: 1; height: 8 }

        Repeater {
            model: panel.streams

            Item {
                id: app
                required property var modelData
                readonly property real vol: modelData.audio ? modelData.audio.volume : 0
                readonly property string label: modelData.properties["application.name"] || modelData.description || modelData.name
                readonly property string detail: modelData.properties["media.name"] || ""
                width: parent.width
                height: 40

                function setFrom(x, w) {
                    if (modelData.audio)
                        modelData.audio.volume = Math.max(0, Math.min(1, x / w));
                }

                Text {
                    id: mute
                    anchors.verticalCenter: parent.verticalCenter
                    text: app.modelData.audio && app.modelData.audio.muted ? "󰖁" : "󰕾"
                    color: app.modelData.audio && app.modelData.audio.muted ? Theme.textFaint : Theme.textSoft
                    font.family: Theme.mono
                    font.pixelSize: Theme.fsLead

                    TapHandler {
                        onTapped: if (app.modelData.audio) app.modelData.audio.muted = !app.modelData.audio.muted
                    }
                    HoverHandler { cursorShape: Qt.PointingHandCursor }
                }

                Text {
                    anchors.left: mute.right
                    anchors.leftMargin: 14
                    anchors.right: pct.left
                    anchors.rightMargin: 10
                    y: 4
                    text: app.label + (app.detail !== "" && app.detail !== app.label ? "  ·  " + app.detail : "")
                    color: Theme.textSoft
                    font.family: Theme.sans
                    font.pixelSize: Theme.fsSmall
                    elide: Text.ElideRight
                }

                Text {
                    id: pct
                    anchors.right: parent.right
                    y: 4
                    text: Math.round(app.vol * 100) + "%"
                    color: Theme.textFaint
                    font.family: Theme.mono
                    font.pixelSize: Theme.fsMeta
                }

                Item {
                    anchors.left: mute.right
                    anchors.leftMargin: 14
                    anchors.right: parent.right
                    y: 22
                    height: 12

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width
                        height: 2
                        color: Theme.line

                        Rectangle {
                            width: parent.width * Math.min(1, app.vol)
                            height: parent.height
                            color: Theme.textSoft
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onPressed: mouse => app.setFrom(mouse.x, width)
                        onPositionChanged: mouse => {
                            if (pressed)
                                app.setFrom(mouse.x, width);
                        }
                    }
                }
            }
        }
    }

    RowLayout {
        x: 22
        width: parent.width - 44
        height: 72
        spacing: Theme.space2xl

        Item {
            id: dial
            implicitWidth: 46
            implicitHeight: implicitWidth
            enabled: panel.ready
            activeFocusOnTab: enabled
            Accessible.role: Accessible.Button
            Accessible.name: panel.muted ? "Reativar som" : "Silenciar"
            Accessible.onPressAction: panel.toggleMute()

            Keys.onSpacePressed: panel.toggleMute()
            Keys.onReturnPressed: panel.toggleMute()
            Keys.onEnterPressed: panel.toggleMute()
            Keys.onLeftPressed: panel.setVolume(panel.volume - 0.05)
            Keys.onDownPressed: panel.setVolume(panel.volume - 0.05)
            Keys.onRightPressed: panel.setVolume(panel.volume + 0.05)
            Keys.onUpPressed: panel.setVolume(panel.volume + 0.05)

            MkBubble {
                anchors.fill: parent
                anchors.margins: 4
                opacity: dial.activeFocus || dialHover.hovered ? 0.45 : 0.23
            }

            Shape {
                anchors.fill: parent

                ShapePath {
                    fillColor: "transparent"
                    strokeColor: Theme.line
                    strokeWidth: 2
                    PathAngleArc { centerX: 23; centerY: 23; radiusX: 20; radiusY: 20; startAngle: 130; sweepAngle: 280 }
                }

                ShapePath {
                    fillColor: "transparent"
                    strokeColor: panel.muted ? Theme.textFaint : Projects.current ? Projects.accent : Theme.copper
                    strokeWidth: 2
                    capStyle: ShapePath.RoundCap
                    PathAngleArc {
                        centerX: 23; centerY: 23; radiusX: 20; radiusY: 20
                        startAngle: 130
                        sweepAngle: 280 * panel.ratio
                    }
                }
            }

            Text {
                anchors.centerIn: parent
                text: panel.muted ? "󰖁" : "󰕾"
                color: dial.activeFocus ? Theme.text : Projects.accent
                font.family: Theme.mono
                font.pixelSize: Theme.fsTitle
            }
            HoverHandler { id: dialHover; cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: panel.toggleMute() }
            WheelHandler {
                onWheel: event => panel.setVolume(panel.volume + 0.05 * Math.sign(event.angleDelta.y))
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: Theme.spaceMd

            RowLayout {
                Layout.fillWidth: true

                Text {
                    text: panel.sink ? (panel.sink.description || panel.sink.name) : "Sem saída de áudio"
                    color: Theme.text
                    font.family: Theme.sans
                    font.pixelSize: Theme.fsBody
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }

                PillButton {
                    text: "−"
                    enabled: panel.ready && panel.volume > 0
                    Accessible.role: Accessible.Button
                    Accessible.name: "Diminuir volume em 5%"
                    Accessible.onPressAction: panel.stepVolume(-0.05)
                    onClicked: panel.stepVolume(-0.05)
                }

                Text {
                    text: Math.round(panel.volume * 100) + "%"
                    color: Theme.textDim
                    font.family: Theme.mono
                    font.pixelSize: Theme.fsBody
                    Layout.minimumWidth: 42
                    horizontalAlignment: Text.AlignHCenter
                    transform: Translate { id: valueShift }

                    NumberAnimation {
                        id: stepMotion
                        target: valueShift
                        property: "y"
                        to: 0
                        duration: Motion.base
                        easing.type: Easing.OutBack
                    }
                    Connections {
                        target: Motion
                        function onDecorativeChanged() {
                            if (!Motion.decorative && stepMotion.running)
                                stepMotion.complete();
                        }
                    }
                }

                PillButton {
                    text: "+"
                    enabled: panel.ready && panel.volume < 1
                    Accessible.role: Accessible.Button
                    Accessible.name: "Aumentar volume em 5%"
                    Accessible.onPressAction: panel.stepVolume(0.05)
                    onClicked: panel.stepVolume(0.05)
                }
            }

            Item {
                id: track
                Layout.fillWidth: true
                implicitHeight: 14

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width
                    height: 4
                    radius: Theme.radiusSmall
                    color: Theme.line

                    Rectangle {
                        width: track.width * panel.ratio
                        height: parent.height
                        radius: Theme.radiusSmall
                        color: Projects.accent
                    }
                }

                MkBubble {
                    anchors.verticalCenter: parent.verticalCenter
                    x: track.width * panel.ratio - width / 2
                    width: Motion.decorative && drag.pressed ? 24 : 14
                    height: Motion.decorative && drag.pressed ? 11 : 14

                    Behavior on width {
                        enabled: Motion.decorative
                        NumberAnimation { duration: Motion.base; easing.type: Easing.OutBack }
                    }
                    Behavior on height {
                        enabled: Motion.decorative
                        NumberAnimation { duration: Motion.base; easing.type: Easing.OutBack }
                    }
                }

                MouseArea {
                    id: drag
                    anchors.fill: parent
                    enabled: panel.ready
                    cursorShape: Qt.PointingHandCursor
                    onPressed: mouse => panel.setVolume(mouse.x / width)
                    onPositionChanged: mouse => {
                        if (pressed)
                            panel.setVolume(mouse.x / width);
                    }
                }
            }
        }
    }
}
