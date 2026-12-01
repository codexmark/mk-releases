import QtQuick

// Chave liga/desliga dos Ajustes. `checked` é o estado; clicar emite
// toggled(novo). Estados (docs/design-mare.md): foco do teclado (Tab) com
// anel de cobre, e Espaço ou Enter trocam; desabilitado, apagado e parado.
Rectangle {
    id: toggle
    property bool checked: false
    signal toggled(bool value)

    implicitWidth: 36
    implicitHeight: 20
    radius: Theme.radiusPill
    opacity: enabled ? 1 : 0.4
    activeFocusOnTab: enabled
    color: checked ? Theme.copper : Theme.line
    border.width: activeFocus ? 1 : 0
    border.color: checked ? Theme.text : Theme.copper

    Behavior on color {
        ColorAnimation { duration: Motion.fast }
    }

    Keys.onSpacePressed: toggle.toggled(!toggle.checked)
    Keys.onReturnPressed: toggle.toggled(!toggle.checked)
    Keys.onEnterPressed: toggle.toggled(!toggle.checked)

    Rectangle {
        x: toggle.checked ? parent.width - width - 2 : 2
        y: 2
        width: 16
        height: 16
        radius: Theme.radiusRound
        color: Theme.ground

        Behavior on x {
            NumberAnimation {
                duration: Motion.fast
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Motion.curve
            }
        }
    }

    HoverHandler { cursorShape: toggle.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor }
    TapHandler { onTapped: toggle.toggled(!toggle.checked) }
}
