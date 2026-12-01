import QtQuick
import QtQuick.Layouts

// O estado vazio de uma lista (issue 15; docs/design-mare.md): uma frase curta
// em sans, apagada ("Nada por aqui."), e, se houver, a dica do que fazer, em
// mono, mais apagada ainda. Some sozinho com `visible: false`.
ColumnLayout {
    property string text: ""
    property string hint: ""

    Layout.fillWidth: true
    spacing: 3

    Text {
        Layout.fillWidth: true
        text: parent.text
        wrapMode: Text.WordWrap
        color: Theme.textDim
        font.family: Theme.sans
        font.pixelSize: Theme.fsText
    }

    Text {
        Layout.fillWidth: true
        visible: parent.hint !== ""
        text: parent.hint
        wrapMode: Text.WordWrap
        color: Theme.textFaint
        font.family: Theme.mono
        font.pixelSize: Theme.fsSmall
    }
}
