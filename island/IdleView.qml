import QtQuick
import Quickshell
import "../core"
import "../services"
import "../ui"

Item {
    id: idle
    property bool hovered: false

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    Row {
        anchors.centerIn: parent
        spacing: 10

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: 8
            height: 8
            radius: 4
            color: Power.low ? Theme.bad : Theme.accent
            SequentialAnimation on opacity {
                id: pulse
                NumberAnimation { to: 0.35; duration: 1400; easing.type: Easing.InOutSine }
                NumberAnimation { to: 1; duration: 1400; easing.type: Easing.InOutSine }
            }
        }

        // now and then instead of all the time: an endless animation keeps the graphics card awake
        Timer {
            interval: 30000
            repeat: true
            running: idle.visible && Theme.speed > 0 && !Energy.onBattery && !Energy.dark
            onTriggered: pulse.restart()
        }

        Txt {
            anchors.verticalCenter: parent.verticalCenter
            text: idle.hovered ? clock.date.toLocaleString(Lang.locale, Lang.t.dateShort) + "   " + Qt.formatTime(clock.date, Config.timeFmt) : Qt.formatTime(clock.date, Config.timeFmt)
            size: 15
            weight: Font.DemiBold
        }

        Icon {
            visible: (Updates.count > 0 || Updates.restart) && !idle.hovered
            anchors.verticalCenter: parent.verticalCenter
            text: Updates.restart ? "󰜉" : "󰚰"
            size: 14
            color: Theme.accent
            hoverable: false
        }
    }
}
