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

    signal clicked

    implicitWidth: label.implicitWidth + 28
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

    Text {
        id: label
        anchors.centerIn: parent
        text: btn.text
        color: btn.primary || btn.selected ? Projects.accent : Theme.text
        font.family: Theme.mono
        font.pixelSize: Theme.fsBody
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
