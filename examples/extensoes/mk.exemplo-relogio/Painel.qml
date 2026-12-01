import QtQuick
import Quickshell
import qs

// Exemplo de painel de extensão (shell/mare/Extensions.js): a hora em
// algumas cidades. Usa os tokens do Maré (`import qs`: o Theme e o Motion do
// shell), sem copiar código dele. Abre pela busca ("Relógio do mundo") ou por
// IPC: qs -c mare ipc call mare toggle ext:mk.exemplo-relogio
Item {
    id: panel

    implicitWidth: 380
    implicitHeight: column.implicitHeight + 40

    readonly property var cidades: [
        { nome: "Porto Velho", fuso: -4 },
        { nome: "São Paulo", fuso: -3 },
        { nome: "Lisboa", fuso: 0 },
        { nome: "Tóquio", fuso: 9 }
    ]

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    function hora(fuso) {
        const utc = clock.date.getTime() + clock.date.getTimezoneOffset() * 60000;
        return Qt.formatTime(new Date(utc + fuso * 3600000), "HH:mm");
    }

    Column {
        id: column
        x: 22
        y: 22
        width: parent.width - 44
        spacing: 12

        Text {
            text: "relógio do mundo"
            color: Theme.text
            font.family: Theme.serif
            font.pixelSize: 20
        }

        Repeater {
            model: panel.cidades

            Row {
                required property var modelData
                width: column.width

                Text {
                    width: parent.width - 80
                    text: modelData.nome
                    color: Theme.textSoft
                    font.family: Theme.sans
                    font.pixelSize: 13
                }
                Text {
                    width: 80
                    horizontalAlignment: Text.AlignRight
                    text: panel.hora(modelData.fuso)
                    color: Theme.copper
                    font.family: Theme.mono
                    font.pixelSize: 13
                }
            }
        }
    }
}
