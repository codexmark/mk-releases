import QtQuick
import QtQuick.Layouts

// Painel do projeto: branch, mudanças, containers, portas e atalhos.
Item {
    implicitWidth: 560
    implicitHeight: column.implicitHeight + 40

    ColumnLayout {
        id: column
        x: 22
        y: 20
        width: parent.width - 44
        spacing: Theme.space2xl

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spaceLg

            Text {
                text: Projects.name
                color: Theme.text
                font.family: Theme.serif
                font.pixelSize: Theme.fsHero
                font.weight: Font.Light
            }

            Text {
                text: Projects.info.branch
                color: Projects.accent
                font.family: Theme.mono
                font.pixelSize: Theme.fsBody
            }

            Item { Layout.fillWidth: true }

            Text {
                text: Projects.info.dirty > 0 ? Projects.info.dirty + " modificados" : "limpo"
                color: Theme.textDim
                font.family: Theme.mono
                font.pixelSize: Theme.fsBody
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.space2xl

            ColumnLayout {
                Layout.preferredWidth: 1
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignTop
                spacing: Theme.spaceMd

                Text {
                    text: "Containers"
                    color: Theme.textDim
                    font.family: Theme.sans
                    font.pixelSize: Theme.fsSmall
                }

                Repeater {
                    model: Projects.info.containers.length > 0
                        ? Projects.info.containers
                        : [{ name: "nenhum container", status: "", running: false }]

                    RowLayout {
                        required property var modelData
                        Layout.fillWidth: true
                        spacing: Theme.spaceMd

                        Rectangle {
                            width: 6
                            height: 6
                            radius: Theme.radius
                            color: modelData.running ? Projects.accent : Theme.textGhost
                        }

                        Text {
                            text: modelData.name
                            color: Theme.text
                            font.family: Theme.mono
                            font.pixelSize: Theme.fsBody
                        }

                        Item { Layout.fillWidth: true }

                        Text {
                            text: modelData.status
                            color: Theme.textDim
                            font.family: Theme.mono
                            font.pixelSize: Theme.fsSmall
                            elide: Text.ElideRight
                            Layout.maximumWidth: 110
                        }
                    }
                }
            }

            ColumnLayout {
                Layout.preferredWidth: 1
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignTop
                spacing: Theme.spaceMd

                Text {
                    text: "Portas abertas"
                    color: Theme.textDim
                    font.family: Theme.sans
                    font.pixelSize: Theme.fsSmall
                }

                Flow {
                    Layout.fillWidth: true
                    spacing: Theme.spaceSm

                    Repeater {
                        model: Projects.info.ports.length > 0 ? Projects.info.ports : ["nenhuma"]

                        Rectangle {
                            required property string modelData
                            width: portText.implicitWidth + 18
                            height: 22
                            radius: Theme.radiusSmall
                            color: "transparent"
                            border.width: 1
                            border.color: Theme.line

                            Text {
                                id: portText
                                anchors.centerIn: parent
                                text: parent.modelData
                                color: Theme.text
                                font.family: Theme.mono
                                font.pixelSize: Theme.fsBody
                            }
                        }
                    }
                }

                Text {
                    text: "Runtime (mise)"
                    color: Theme.textDim
                    font.family: Theme.sans
                    font.pixelSize: Theme.fsSmall
                    Layout.topMargin: 4
                }

                Text {
                    text: Projects.info.runtime !== "" ? Projects.info.runtime : "padrão do sistema"
                    color: Theme.text
                    font.family: Theme.mono
                    font.pixelSize: Theme.fsBody
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
            }
        }

        Row {
            spacing: Theme.spaceMd

            PillButton {
                text: "lazygit"
                primary: true
                onClicked: {
                    Projects.openHere("lazygit");
                    Mare.close();
                }
            }

            PillButton {
                text: "lazydocker"
                onClicked: {
                    Projects.openHere("lazydocker");
                    Mare.close();
                }
            }

            PillButton {
                text: "terminal aqui"
                onClicked: {
                    Projects.openHere("");
                    Mare.close();
                }
            }
        }
    }
}
