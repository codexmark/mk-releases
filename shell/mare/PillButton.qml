import QtQuick

// Botão arredondado dos painéis. `primary` usa a cor do projeto; `selected`
// marca a opção escolhida. Estados (catálogo em docs/design-mare.md):
//   hover: fundo elevado; pressionado: um tom abaixo;
//   foco do teclado (Tab): borda de cobre, e Enter ou Espaço clicam;
//   desabilitado (enabled: false): apagado, sem hover nem clique.
Rectangle {
    id: btn

    property string text: ""
    property bool primary: false
    property bool selected: false
    property bool glassSelection: false
    property color swatch: "transparent"

    signal clicked

    implicitWidth: caption.implicitWidth + 28
    implicitHeight: 34
    radius: Theme.radiusSmall
    opacity: enabled ? 1 : 0.4
    activeFocusOnTab: enabled
    color: tap.pressed ? Theme.surfaceLow : hover.hovered ? Theme.raised : "transparent"
    border.width: 1
    border.color: activeFocus ? Theme.copper : primary || selected ? Projects.accent : Theme.line

    Behavior on color {
        ColorAnimation { duration: Motion.fast }
    }

    Keys.onReturnPressed: btn.clicked()
    Keys.onEnterPressed: btn.clicked()
    Keys.onSpacePressed: btn.clicked()

    Loader {
        anchors.fill: parent
        anchors.margins: 1
        active: btn.glassSelection
        sourceComponent: MkBubble {
            tint: btn.swatch.a > 0 ? btn.swatch : Projects.accent
            opacity: btn.selected ? 0.38 : 0
            scale: Motion.decorative && !btn.selected ? 0.82 : 1
            visible: opacity > 0

            Behavior on opacity {
                enabled: Motion.decorative
                NumberAnimation { duration: Motion.base }
            }
            Behavior on scale {
                enabled: Motion.decorative
                NumberAnimation {
                    duration: Motion.spatial
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Motion.spatialCurve
                }
            }
        }
    }

    Row {
        id: caption
        anchors.centerIn: parent
        spacing: 7

        Rectangle {
            visible: btn.swatch.a > 0
            anchors.verticalCenter: parent.verticalCenter
            width: 9
            height: width
            radius: width / 2
            color: btn.swatch
        }

        Text {
            text: btn.text
            color: btn.primary || btn.selected ? Projects.accent : Theme.text
            font.family: Theme.mono
            font.pixelSize: Theme.fsBody
        }
    }

    HoverHandler {
        id: hover
        cursorShape: btn.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
    }

    TapHandler {
        id: tap
        onTapped: btn.clicked()
    }
}
