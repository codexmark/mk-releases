import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Notifications

// Aviso passageiro: a pílula cresce com a notificação e volta sozinha.
// Clique abre a ação do app; o × descarta.
Item {
    id: toast

    readonly property var n: Notifs.toastItem

    implicitWidth: 440
    implicitHeight: Math.max(76, row.implicitHeight + 32)

    MkBubble {
        id: flash
        x: Theme.spaceLg
        y: Theme.spaceLg
        width: 44
        height: width
        tint: toast.n && toast.n.urgency === NotificationUrgency.Critical ? Theme.alert : Projects.current ? Projects.accent : Theme.copper
        opacity: 0
        visible: opacity > 0
    }

    SequentialAnimation {
        id: arrival
        PauseAnimation { duration: Motion.contentDelay * 3 }
        ParallelAnimation {
            NumberAnimation { target: flash; property: "scale"; from: 0.65; to: 1.7; duration: Motion.slow; easing.type: Easing.OutCubic }
            NumberAnimation { target: flash; property: "opacity"; from: 0.65; to: 0; duration: Motion.slow }
        }
    }

    onNChanged: if (n && Motion.decorative) arrival.restart()
    Component.onCompleted: {
        if (n && Motion.decorative && !arrival.running)
            arrival.start();
    }
    Connections {
        target: Motion
        function onDecorativeChanged() {
            if (!Motion.decorative && arrival.running)
                arrival.complete();
        }
    }

    RowLayout {
        id: row
        x: 18
        y: 16
        width: parent.width - 36
        spacing: Theme.spaceXl

        NotifIcon {
            notification: toast.n
            Layout.alignment: Qt.AlignTop
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 3

            RowLayout {
                Layout.fillWidth: true

                Text {
                    text: toast.n ? (toast.n.appName || "Notificação") : ""
                    color: toast.n && toast.n.urgency === NotificationUrgency.Critical ? Theme.alert : Theme.textDim
                    font.family: Theme.mono
                    font.pixelSize: Theme.fsSmall
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                }

                Text {
                    text: "×"
                    color: Theme.textDim
                    font.family: Theme.sans
                    font.pixelSize: Theme.fsTitle

                    HoverHandler { cursorShape: Qt.PointingHandCursor }
                    TapHandler {
                        onTapped: {
                            if (toast.n)
                                toast.n.dismiss();
                            Mare.close();
                        }
                    }
                }
            }

            Text {
                text: toast.n ? toast.n.summary : ""
                color: Theme.text
                font.family: Theme.sans
                font.pixelSize: Theme.fsLead
                font.weight: Font.Medium
                Layout.fillWidth: true
                elide: Text.ElideRight
            }

            Text {
                visible: text !== ""
                text: toast.n ? toast.n.body : ""
                textFormat: Text.PlainText
                color: Theme.textSoft
                font.family: Theme.sans
                font.pixelSize: Theme.fsText
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                maximumLineCount: 2
                elide: Text.ElideRight
            }
        }
    }

    TapHandler {
        onTapped: {
            if (toast.n)
                Notifs.activate(toast.n);
            Mare.close();
        }
    }
}
