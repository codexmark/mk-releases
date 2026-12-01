import QtQuick
import QtQuick.Layouts

// Sistema: quatro blocos com valor atual e o último minuto em gráfico,
// mais o disco e um atalho para o MkPulso (o monitor do Mk, apps/mkpulso).
Item {
    id: panel

    readonly property color warn: Theme.alert

    implicitWidth: 520
    implicitHeight: column.implicitHeight + 40

    component Tile: Rectangle {
        id: tile

        property string label: ""
        property string value: ""
        property string detail: ""
        property var history: []
        property bool hot: false
        property bool normalize: false

        Layout.fillWidth: true
        implicitHeight: 104
        radius: Theme.radiusSmall
        color: Theme.surfaceLow
        border.width: 1
        border.color: hot ? panel.warn : Theme.line

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 12
            spacing: Theme.spaceXs

            RowLayout {
                Layout.fillWidth: true

                Text {
                    text: tile.label
                    color: Theme.textDim
                    font.family: Theme.sans
                    font.pixelSize: Theme.fsSmall
                    Layout.fillWidth: true
                }

                Text {
                    text: tile.detail
                    color: Theme.textFaint
                    font.family: Theme.mono
                    font.pixelSize: Theme.fsSmall
                }
            }

            Text {
                text: tile.value
                color: tile.hot ? panel.warn : Theme.text
                font.family: Theme.sans
                font.pixelSize: Theme.fsDisplay
                font.weight: Font.DemiBold
            }

            Sparkline {
                Layout.fillWidth: true
                Layout.fillHeight: true
                values: tile.history
                normalize: tile.normalize
                color: tile.hot ? panel.warn : Projects.accent
            }
        }
    }

    ColumnLayout {
        id: column
        x: 20
        y: 20
        width: parent.width - 40
        spacing: Theme.space

        RowLayout {
            Layout.fillWidth: true

            Text {
                text: "Sistema"
                color: Theme.text
                font.family: Theme.serif
                font.pixelSize: Theme.fsDisplay
                font.weight: Font.Light
                Layout.fillWidth: true
            }

            PillButton {
                text: "MkPulso"
                onClicked: {
                    Hypr.exec("mkpulso");
                    Mare.close();
                }
            }
        }

        GridLayout {
            Layout.fillWidth: true
            columns: 2
            rowSpacing: Theme.space
            columnSpacing: Theme.space

            Tile {
                label: "CPU"
                value: Math.round(Stats.cpu * 100) + "%"
                history: Stats.cpuHistory
                hot: Stats.cpu > 0.9
            }

            Tile {
                label: "Memória"
                value: Math.round(Stats.mem * 100) + "%"
                detail: Stats.memUsedGb.toFixed(1).replace(".", ",") + " / " + Math.round(Stats.memTotalGb) + " GB"
                history: Stats.memHistory
                hot: Stats.mem > 0.9
            }

            Tile {
                label: "Temperatura"
                value: Stats.temp > 0 ? Math.round(Stats.temp) + "°C" : "—"
                history: Stats.tempHistory
                hot: Stats.temp > 90
            }

            Tile {
                label: "Rede"
                value: "↓ " + Stats.rate(Stats.rxRate)
                detail: "↑ " + Stats.rate(Stats.txRate)
                history: Stats.netHistory
                normalize: true
            }

            // Só com uma placa que diz quanto está ocupada (hoje, amdgpu):
            // nas outras não há número, e o Mk não inventa um.
            Tile {
                visible: Stats.gpu >= 0
                label: "GPU"
                value: Math.round(Math.max(0, Stats.gpu) * 100) + "%"
                detail: Stats.vramTotalGb > 0 ? Stats.vramUsedGb.toFixed(1).replace(".", ",") + " / " + Math.round(Stats.vramTotalGb) + " GB" : ""
                history: Stats.gpuHistory
                hot: Stats.gpu > 0.95
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spaceLg

            Text {
                text: "Disco /"
                color: Theme.textDim
                font.family: Theme.sans
                font.pixelSize: Theme.fsBody
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 4
                radius: Theme.radiusSmall
                color: Theme.line

                Rectangle {
                    width: parent.width * Stats.disk
                    height: parent.height
                    radius: Theme.radiusSmall
                    color: Stats.disk > 0.95 ? panel.warn : Projects.accent
                }
            }

            Text {
                text: Math.round(Stats.diskUsedGb) + " / " + Math.round(Stats.diskTotalGb) + " GB"
                color: Theme.textDim
                font.family: Theme.mono
                font.pixelSize: Theme.fsSmall
            }
        }
    }
}
