import QtQuick

// Campo de texto da direção Folha (issue 15; catálogo em docs/design-mare.md):
// mono, cursor de cobre, um exemplo apagado enquanto está vazio, e uma linha
// embaixo que acende com o foco e fica cobre com erro. A raiz é um
// FocusScope: quem usa chama forceActiveFocus() e lê activeFocus nele.
//   text, placeholder, error, password (com reveal), size
//   accepted(): Enter;  edited(): o texto mudou pela pessoa
FocusScope {
    id: field

    property alias text: input.text
    property string placeholder: ""
    property bool error: false
    property bool password: false
    property bool reveal: false
    property int size: Theme.fsBody
    // Para o que o campo não expõe (selectAll, Keys de quem usa...).
    readonly property alias input: input

    signal accepted
    signal edited

    implicitHeight: 32
    implicitWidth: 200

    TextInput {
        id: input
        anchors.fill: parent
        anchors.bottomMargin: 5
        focus: true
        verticalAlignment: TextInput.AlignVCenter
        echoMode: field.password && !field.reveal ? TextInput.Password : TextInput.Normal
        passwordCharacter: "•"
        color: Theme.text
        selectionColor: Theme.copper
        font.family: Theme.mono
        font.pixelSize: field.size
        clip: true
        selectByMouse: true
        cursorDelegate: Rectangle {
            width: 2
            color: Theme.copper
            visible: input.activeFocus
        }
        onTextEdited: field.edited()
        Keys.onReturnPressed: field.accepted()
        Keys.onEnterPressed: field.accepted()

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: input.text === ""
            text: field.placeholder
            color: Theme.textFaint
            font.family: Theme.mono
            font.pixelSize: field.size
        }
    }

    Rectangle {
        anchors.bottom: parent.bottom
        width: parent.width
        height: 1
        color: field.error ? Theme.copper : input.activeFocus ? Theme.line : Theme.hairline
    }
}
