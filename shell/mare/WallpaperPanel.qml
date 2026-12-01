import QtQuick
import QtQuick.Layouts
import Quickshell
import "Search.js" as Search

// Papéis de parede de <imagens>/Wallpapers (Wallpaper.dir), 12 por página.
// Clique aplica; a interface toma o matiz da imagem escolhida. O campo no alto
// filtra pelo nome do arquivo, com o motor da busca da ilha (Search.js: sem
// acento, palavras soltas, os que mais combinam primeiro).
Item {
    id: panel

    readonly property int perPage: 12
    property string query: ""
    // A tela deste painel e se a escolha vale só para ela (issue 22).
    // A tela onde o painel está aberto (Mare.at, issue 17).
    readonly property string screenName: Mare.at
    readonly property bool manyScreens: Quickshell.screens.length > 1
    property bool onlyHere: manyScreens && Wallpaper.perScreen[screenName] !== undefined
    readonly property string shownHere: Wallpaper.pathFor(screenName)
    // O nome que se busca: o do arquivo sem extensão nem número de ordem.
    function nameOf(path) {
        return path.split("/").pop().replace(/\.[^.]+$/, "").replace(/^[0-9]+(-[0-9]+)?-/, "").replace(/[-_]+/g, " ");
    }
    readonly property var files: query.trim() === "" ? Wallpaper.files
        : Search.ranked(query, Wallpaper.files.map(f => ({ title: panel.nameOf(f), path: f })), Wallpaper.files.length).map(x => x.path)
    property int page: Math.max(0, Math.floor(Wallpaper.files.indexOf(Wallpaper.current) / perPage))
    readonly property int pages: Math.max(1, Math.ceil(files.length / perPage))
    readonly property var shown: files.slice(page * perPage, page * perPage + perPage)
    onQueryChanged: page = 0

    implicitWidth: 4 * 150 + 3 * 10 + 44
    implicitHeight: column.implicitHeight + 40

    Component.onCompleted: {
        Wallpaper.refresh();
        filter.forceActiveFocus();
    }

    ColumnLayout {
        id: column
        x: 22
        y: 20
        width: parent.width - 44
        spacing: Theme.spaceLg

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.space

            Text {
                text: "Papel de parede"
                color: Theme.text
                font.family: Theme.serif
                font.pixelSize: Theme.fsDisplay
                font.weight: Font.Light
            }

            Rectangle {
                visible: Wallpaper.primary !== ""
                width: 12
                height: 12
                radius: Theme.radiusLarge
                color: Wallpaper.primary
            }

            Item { Layout.fillWidth: true }

            // Com mais de uma tela: a escolha vale só para esta.
            PillButton {
                visible: panel.manyScreens
                text: "só nesta tela"
                selected: panel.onlyHere
                onClicked: {
                    if (panel.onlyHere && Wallpaper.perScreen[panel.screenName] !== undefined)
                        Wallpaper.setFor(panel.screenName, "");
                    panel.onlyHere = !panel.onlyHere;
                }
            }

            PillButton {
                text: "aleatório"
                onClicked: Wallpaper.random()
            }

            PillButton {
                text: "‹"
                onClicked: panel.page = (panel.page - 1 + panel.pages) % panel.pages
            }

            Text {
                text: (panel.page + 1) + "/" + panel.pages
                color: Theme.textDim
                font.family: Theme.mono
                font.pixelSize: Theme.fsBody
            }

            PillButton {
                text: "›"
                onClicked: panel.page = (panel.page + 1) % panel.pages
            }
        }

        // Digite para filtrar ("duna", "madeira").
        MkField {
            id: filter
            Layout.fillWidth: true
            placeholder: "procurar pelo nome…"
            onTextChanged: panel.query = text
        }

        GridLayout {
            columns: 4
            rowSpacing: Theme.space
            columnSpacing: Theme.space

            Repeater {
                model: panel.shown

                Rectangle {
                    id: thumb
                    required property string modelData
                    readonly property bool current: modelData === panel.shownHere

                    Layout.preferredWidth: 150
                    Layout.preferredHeight: 86
                    radius: Theme.radiusSmall
                    color: Theme.surfaceLow
                    border.width: current ? 2 : 1
                    border.color: current ? Projects.accent : hover.hovered ? Theme.textDim : Theme.line
                    clip: true

                    Image {
                        anchors.fill: parent
                        anchors.margins: thumb.current ? 3 : 1
                        source: Wallpaper.url(thumb.modelData)
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        sourceSize.width: 300
                        sourceSize.height: 172
                    }

                    HoverHandler {
                        id: hover
                        cursorShape: Qt.PointingHandCursor
                    }

                    TapHandler {
                        onTapped: {
                            if (panel.onlyHere)
                                Wallpaper.setFor(panel.screenName, thumb.modelData);
                            else
                                Wallpaper.set(thumb.modelData);
                        }
                    }
                }
            }
        }

        MkEmpty {
            visible: Wallpaper.files.length > 0 && panel.files.length === 0
            text: "Nenhum papel de parede com esse nome."
        }

        Text {
            visible: Wallpaper.files.length === 0
            text: "Coloque imagens em " + Wallpaper.dir.replace(Quickshell.env("HOME"), "~") + "."
            color: Theme.textDim
            font.family: Theme.sans
            font.pixelSize: Theme.fsText
        }
    }
}
