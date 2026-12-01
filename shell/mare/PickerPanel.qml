import QtQuick
import QtQuick.Layouts

// Escolha um projeto de ~/Work para este workspace (os que já estão em outro
// não aparecem) ou deixe livre. Só abre quando chamado (toggle picker): num
// workspace vazio quem convida a começar é a folha do Backdrop.
Item {
    id: panel

    readonly property var taken: Object.keys(Projects.bindings).map(k => Projects.bindings[k].name)
    readonly property var choices: Projects.dirs.filter(d => taken.indexOf(d.name) < 0).slice(0, 7)

    implicitWidth: 460
    implicitHeight: column.implicitHeight + 44

    Component.onCompleted: Projects.refreshDirs()

    function pick(name, dir) {
        Projects.bind(Projects.focusedId, name, dir);
        Projects.openIn(dir, "");
        Mare.close();
    }

    ColumnLayout {
        id: column
        x: 22
        y: 22
        width: parent.width - 44
        spacing: Theme.spaceLg

        RowLayout {
            spacing: Theme.space

            Text {
                text: "Workspace " + Projects.focusedId
                color: Theme.text
                font.family: Theme.serif
                font.pixelSize: Theme.fsHero
                font.weight: Font.Light
            }

            Text {
                text: Projects.windowCount > 0 ? "sem projeto" : "novo"
                color: Theme.textDim
                font.family: Theme.mono
                font.pixelSize: Theme.fsBody
            }
        }

        Text {
            Layout.fillWidth: true
            text: "O que vai acontecer aqui? Escolha um projeto de ~/Work ou deixe livre."
            color: Theme.textSoft
            font.family: Theme.sans
            font.pixelSize: Theme.fsLead
            wrapMode: Text.WordWrap
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: Theme.spaceHair

            Repeater {
                // desc: a pasta onde o repositório está, relativa a ~/Work (ex.: projetos/kram-all)
                model: panel.choices.map(d => ({ name: d.name, dir: d.dir, desc: d.dir.replace(Projects.workDir + "/", "").replace(/\/?[^\/]+$/, "") || "~/Work" }))
                    .concat([{ name: "livre", dir: "", desc: "sem projeto" }])

                Rectangle {
                    id: row
                    required property var modelData
                    Layout.fillWidth: true
                    implicitHeight: 44
                    radius: Theme.radiusSmall
                    color: hover.hovered ? Theme.raised : "transparent"

                    Behavior on color {
                        ColorAnimation { duration: Motion.fast }
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        spacing: Theme.spaceLg

                        Rectangle {
                            width: 18
                            height: 7
                            radius: Theme.radiusMid
                            color: Theme.accentFor(row.modelData.name)
                        }

                        Text {
                            text: row.modelData.name
                            color: Theme.text
                            font.family: Theme.sans
                            font.pixelSize: Theme.fsLead
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }

                        Text {
                            text: row.modelData.desc
                            color: Theme.textDim
                            font.family: Theme.mono
                            font.pixelSize: Theme.fsBody
                            elide: Text.ElideLeft
                            horizontalAlignment: Text.AlignRight
                            Layout.maximumWidth: 190
                        }
                    }

                    HoverHandler {
                        id: hover
                        cursorShape: Qt.PointingHandCursor
                    }

                    TapHandler {
                        onTapped: panel.pick(row.modelData.name, row.modelData.dir)
                    }
                }
            }
        }

        MkEmpty {
            visible: Projects.dirs.length === 0
            text: "Nenhum projeto em ~/Work ainda."
        }
    }
}
