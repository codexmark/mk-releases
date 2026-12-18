import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Mpris

// Tocando agora: capa, faixa, progresso (clique para pular) e controles.
// Com mais de um player, os nomes deles aparecem em cima para trocar.
Item {
    id: panel

    readonly property var p: Media.player

    implicitWidth: 480
    implicitHeight: column.implicitHeight + 40

    ColumnLayout {
        id: column
        x: 20
        y: 20
        width: parent.width - 40
        spacing: Theme.spaceXl

        Row {
            visible: Media.players.length > 1
            spacing: Theme.spaceSm

            Repeater {
                model: Media.players

                PillButton {
                    required property var modelData
                    text: modelData.identity
                    selected: modelData === panel.p
                    // Escolher fixa o player; tocar de novo no escolhido solta
                    // (volta a valer quem está tocando).
                    onClicked: Media.pinned = Media.pinned === modelData ? null : modelData
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.space2xl

            Rectangle {
                implicitWidth: 96
                implicitHeight: 96
                radius: Theme.radiusSmall
                color: Theme.surfaceLow
                border.width: 1
                border.color: Theme.line
                clip: true

                // A capa (issue 20): em segundo plano e pequena (192 px, o
                // cache do Qt guarda nesse tamanho). Sem capa, ou com uma que
                // não carrega (arquivo que sumiu, endereço quebrado), fica a
                // nota no lugar, nunca um quadrado vazio.
                Image {
                    id: cover
                    anchors.fill: parent
                    // Só capa em arquivo, a não ser que a pessoa ligue as da
                    // internet (Ajustes › Som): o Maré não vai à rede sozinho.
                    readonly property string art: panel.p ? panel.p.trackArtUrl : ""
                    source: art.startsWith("file://") || art.startsWith("/") || Settings.get("media.remoteArt") ? art : ""
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    sourceSize.width: 192
                    sourceSize.height: 192
                    visible: status === Image.Ready
                }

                Text {
                    anchors.centerIn: parent
                    visible: cover.status !== Image.Ready
                    text: "󰎈"
                    color: Projects.accent
                    font.family: Theme.mono
                    font.pixelSize: Theme.fsIcon
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Theme.spaceXs

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.space

                    Text {
                        text: panel.p ? panel.p.identity : ""
                        color: Theme.textDim
                        font.family: Theme.mono
                        font.pixelSize: Theme.fsSmall
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                    }

                    Row {
                        visible: Sound.enabled && panel.p !== null && panel.p.playbackState === MprisPlaybackState.Playing
                        spacing: Theme.spaceXs

                        Repeater {
                            model: 9

                            Rectangle {
                                required property int index
                                readonly property real energy: parent.visible ? (Sound.levels[index * 3] || 0) : 0
                                anchors.verticalCenter: parent.verticalCenter
                                width: 3
                                height: 3 + 13 * energy
                                radius: Theme.radiusPill
                                color: Theme.mix(Theme.textFaint, Projects.accent, energy)
                            }
                        }
                    }
                }

                Text {
                    text: panel.p ? panel.p.trackTitle : "Nada tocando"
                    color: Theme.text
                    font.family: Theme.sans
                    font.pixelSize: Theme.fsSubtitle
                    font.weight: Font.DemiBold
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                }

                Text {
                    text: panel.p ? panel.p.trackArtist : ""
                    color: Theme.textSoft
                    font.family: Theme.sans
                    font.pixelSize: Theme.fsText
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                }

                Text {
                    visible: text !== ""
                    text: panel.p ? panel.p.trackAlbum : ""
                    color: Theme.textDim
                    font.family: Theme.sans
                    font.pixelSize: Theme.fsBody
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                }
            }
        }

        ColumnLayout {
            visible: panel.p !== null && panel.p.lengthSupported && panel.p.length > 0
            Layout.fillWidth: true
            spacing: Theme.spaceSm

            Item {
                Layout.fillWidth: true
                implicitHeight: 12

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width
                    height: 4
                    radius: Theme.radiusSmall
                    color: Theme.line

                    Rectangle {
                        width: panel.p && panel.p.length > 0 ? parent.width * Math.min(1, panel.p.position / panel.p.length) : 0
                        height: parent.height
                        radius: Theme.radiusSmall
                        color: Projects.accent
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    enabled: panel.p !== null && panel.p.canSeek
                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: mouse => {
                        const target = panel.p.length * mouse.x / width;
                        panel.p.seek(target - panel.p.position);
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true

                Text {
                    text: panel.p ? Media.format(panel.p.position) : ""
                    color: Theme.textDim
                    font.family: Theme.mono
                    font.pixelSize: Theme.fsSmall
                }

                Item { Layout.fillWidth: true }

                Text {
                    text: panel.p ? Media.format(panel.p.length) : ""
                    color: Theme.textDim
                    font.family: Theme.mono
                    font.pixelSize: Theme.fsSmall
                }
            }
        }

        Row {
            Layout.alignment: Qt.AlignHCenter
            spacing: Theme.spaceXl

            Repeater {
                model: [
                    { icon: "󰒮", act: "prev", big: false },
                    { icon: panel.p && panel.p.isPlaying ? "󰏤" : "󰐊", act: "toggle", big: true },
                    { icon: "󰒭", act: "next", big: false }
                ]

                Rectangle {
                    id: control
                    required property var modelData
                    width: modelData.big ? 52 : 40
                    height: width
                    radius: width / 2
                    color: modelData.big ? Projects.accent : hover.hovered ? Theme.raised : "transparent"
                    border.width: modelData.big ? 0 : 1
                    border.color: Theme.line
                    anchors.verticalCenter: parent.verticalCenter

                    Text {
                        anchors.centerIn: parent
                        text: control.modelData.icon
                        color: control.modelData.big ? Theme.ground : Theme.text
                        font.family: Theme.mono
                        font.pixelSize: control.modelData.big ? Theme.fsAction : Theme.fsSubtitle
                    }

                    HoverHandler {
                        id: hover
                        cursorShape: Qt.PointingHandCursor
                    }

                    TapHandler {
                        onTapped: {
                            if (!panel.p)
                                return;
                            if (control.modelData.act === "prev")
                                panel.p.previous();
                            else if (control.modelData.act === "next")
                                panel.p.next();
                            else
                                panel.p.togglePlaying();
                        }
                    }
                }
            }
        }
    }
}
