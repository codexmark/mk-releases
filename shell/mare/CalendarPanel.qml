import QtQuick
import QtQuick.Layouts
import Quickshell

// Mês com a semana começando no domingo; o dia de hoje na cor do projeto.
Item {
    id: panel

    property int year: clock.date.getFullYear()
    property int month: clock.date.getMonth()

    readonly property var cells: monthCells(year, month, clock.date)

    implicitWidth: 600
    implicitHeight: 320

    // --- puro: início ---
    // Daqui até "puro: fim" nada toca no relógio nem no painel: são contas de
    // data, testadas fora do shell com node (tests/js/CalendarPanel.test.mjs).
    // `y` é o ano, `m` o mês de 0 a 11 e `today` um Date.
    readonly property var months: ["janeiro", "fevereiro", "março", "abril", "maio", "junho", "julho",
        "agosto", "setembro", "outubro", "novembro", "dezembro"]
    readonly property var weekdays: ["domingo", "segunda", "terça", "quarta", "quinta", "sexta", "sábado"]

    // 42 células (6 semanas): dias do mês anterior e do próximo ficam apagados.
    function monthCells(y, m, today) {
        const first = new Date(y, m, 1).getDay();
        const days = new Date(y, m + 1, 0).getDate();
        const prevDays = new Date(y, m, 0).getDate();
        const out = [];
        for (let i = 0; i < 42; i++) {
            const d = i - first + 1;
            const inMonth = d >= 1 && d <= days;
            out.push({
                day: inMonth ? d : d < 1 ? prevDays + d : d - days,
                inMonth: inMonth,
                today: inMonth && d === today.getDate() && m === today.getMonth() && y === today.getFullYear(),
                weekend: i % 7 === 0 || i % 7 === 6
            });
        }
        return out;
    }

    // O mês que fica `delta` meses adiante (ou atrás): { year, month }.
    function shifted(y, m, delta) {
        const d = new Date(y, m + delta, 1);
        return { year: d.getFullYear(), month: d.getMonth() };
    }

    // "segunda, 23 de novembro".
    function dayLine(date) {
        return weekdays[date.getDay()] + ", " + date.getDate() + " de " + months[date.getMonth()];
    }
    // --- puro: fim ---

    function shift(delta) {
        const next = shifted(year, month, delta);
        year = next.year;
        month = next.month;
        if (Motion.decorative) {
            roll.stop();
            roll.from = delta * 20;
            roll.start();
        }
    }

    NumberAnimation {
        id: roll
        target: drum
        property: "y"
        to: 0
        duration: Motion.base
        easing.type: Easing.OutCubic
    }
    Connections {
        target: Motion
        function onDecorativeChanged() {
            if (!Motion.decorative && roll.running)
                roll.complete();
        }
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    RowLayout {
        anchors.fill: parent
        anchors.margins: 22
        spacing: 26

        ColumnLayout {
            Layout.preferredWidth: 252
            Layout.alignment: Qt.AlignTop
            spacing: Theme.space

            RowLayout {
                Layout.fillWidth: true

                Item {
                    Layout.fillWidth: true
                    implicitHeight: monthLabel.implicitHeight
                    clip: true

                    Text {
                        id: monthLabel
                        width: parent.width
                        anchors.verticalCenter: parent.verticalCenter
                        text: panel.months[panel.month] + " " + panel.year
                        elide: Text.ElideRight
                        color: Theme.text
                        font.family: Theme.serif
                        font.pixelSize: Theme.fsDisplay
                        font.weight: Font.Light
                        transform: Translate { id: drum }
                    }
                }

                Repeater {
                    model: [{ label: "‹", delta: -1 }, { label: "›", delta: 1 }]

                    PillButton {
                        required property var modelData
                        implicitWidth: 28
                        text: modelData.label
                        Accessible.role: Accessible.Button
                        Accessible.name: modelData.delta < 0 ? "Mês anterior" : "Próximo mês"
                        Accessible.onPressAction: panel.shift(modelData.delta)
                        onClicked: panel.shift(modelData.delta)
                    }
                }
            }

            GridLayout {
                columns: 7
                rowSpacing: Theme.spaceHair
                columnSpacing: Theme.spaceHair

                Repeater {
                    model: ["D", "S", "T", "Q", "Q", "S", "S"]

                    Text {
                        required property string modelData
                        Layout.preferredWidth: 34
                        horizontalAlignment: Text.AlignHCenter
                        text: modelData
                        color: Theme.textFaint
                        font.family: Theme.mono
                        font.pixelSize: Theme.fsSmall
                    }
                }

                Repeater {
                    model: panel.cells

                    Rectangle {
                        required property var modelData
                        Layout.preferredWidth: 34
                        Layout.preferredHeight: 30
                        radius: Theme.radiusSmall
                        color: modelData.today ? Projects.accent : "transparent"

                        Text {
                            anchors.centerIn: parent
                            text: parent.modelData.day
                            color: parent.modelData.today ? Theme.ground
                                : !parent.modelData.inMonth ? Theme.textGhost
                                : parent.modelData.weekend ? Theme.textDim : Theme.text
                            font.family: Theme.mono
                            font.pixelSize: Theme.fsBody
                        }
                    }
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignTop
            spacing: Theme.spaceSm

            Text {
                text: Qt.formatDateTime(clock.date, "hh:mm")
                color: Theme.text
                font.family: Theme.sans
                font.pixelSize: Theme.fsJumbo
                font.weight: Font.DemiBold
            }

            Text {
                text: panel.dayLine(clock.date)
                color: Theme.textSoft
                font.family: Theme.sans
                font.pixelSize: Theme.fsLead
            }

            // Clima: agora, mínima e máxima, e as próximas horas.
            ColumnLayout {
                visible: Weather.ready
                Layout.topMargin: 18
                spacing: Theme.space

                RowLayout {
                    spacing: Theme.spaceLg

                    Text {
                        text: Weather.ready ? Weather.icon(Weather.data.code, Weather.data.day) : ""
                        color: Projects.accent
                        font.family: Theme.mono
                        font.pixelSize: Theme.fsIcon
                    }

                    ColumnLayout {
                        spacing: 0

                        Text {
                            text: Weather.ready ? Weather.data.temp + "°  " + Weather.describe(Weather.data.code) : ""
                            color: Theme.text
                            font.family: Theme.sans
                            font.pixelSize: Theme.fsGlyph
                            font.weight: Font.Medium
                        }

                        Text {
                            text: Weather.ready ? Weather.data.city + " · " + Weather.data.min + "° / " + Weather.data.max + "° · sensação " + Weather.data.feels + "°" : ""
                            color: Theme.textDim
                            font.family: Theme.sans
                            font.pixelSize: Theme.fsSmall
                        }
                    }
                }

                Row {
                    spacing: Theme.spaceLg

                    Repeater {
                        model: Weather.ready ? Weather.data.hours.slice(0, 5) : []

                        Column {
                            required property var modelData
                            spacing: 3

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: parent.modelData.time
                                color: Theme.textFaint
                                font.family: Theme.mono
                                font.pixelSize: Theme.fsMeta
                            }

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: Weather.icon(parent.modelData.code, true)
                                color: Theme.textSoft
                                font.family: Theme.mono
                                font.pixelSize: Theme.fsLead
                            }

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: parent.modelData.temp + "°"
                                color: Theme.text
                                font.family: Theme.mono
                                font.pixelSize: Theme.fsSmall
                            }
                        }
                    }
                }
            }

            Text {
                visible: Weather.data !== null && !Weather.ready
                Layout.topMargin: 18
                text: Weather.data && Weather.data.error ? "Clima: " + Weather.data.error : ""
                color: Theme.textDim
                font.family: Theme.sans
                font.pixelSize: Theme.fsBody
            }
        }
    }
}
