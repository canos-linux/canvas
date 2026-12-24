import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Services.SystemTray
import "../core"
import "../services"
import "../ui"

// slim bar behind the island: workspaces and window title left, status right
Rectangle {
    id: bar
    property var win
    property real k: 1
    color: Theme.panel

    Row {
        anchors.left: parent.left
        anchors.leftMargin: 16
        anchors.verticalCenter: parent.verticalCenter
        spacing: 16
        WsDots { anchors.verticalCenter: parent.verticalCenter; scale: bar.k; transformOrigin: Item.Left }
        Txt {
            anchors.verticalCenter: parent.verticalCenter
            leftPadding: 60 * (bar.k - 1)
            width: Math.min(implicitWidth, bar.width / 2 - 340 * bar.k)
            visible: width > 60
            text: ToplevelManager.activeToplevel?.title ?? ""
            size: 13 * bar.k
            color: Theme.subtext
            elide: Text.ElideRight
        }
    }

    component Glyph: Icon {
        anchors.verticalCenter: parent.verticalCenter
        size: 17 * bar.k
    }

    Row {
        anchors.right: parent.right
        anchors.rightMargin: 16
        anchors.verticalCenter: parent.verticalCenter
        spacing: 14 * bar.k

        Repeater {
            model: SystemTray.items
            Item {
                anchors.verticalCenter: parent.verticalCenter
                width: 17 * bar.k
                height: width
                IconImage { anchors.fill: parent; source: modelData.icon }
                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onClicked: mouse => {
                        if (mouse.button === Qt.LeftButton && !modelData.onlyMenu) modelData.activate()
                        else if (modelData.hasMenu) {
                            const p = mapToItem(null, 0, height)
                            modelData.display(bar.win, p.x, p.y + 8)
                        }
                    }
                }
            }
        }
        Glyph { visible: Bt.powered; text: Bt.icon; onClicked: IslandState.toggleOverlay("bt") }
        Glyph { text: Net.icon; onClicked: IslandState.toggleOverlay("wifi") }
        Glyph { text: Audio.icon; onClicked: IslandState.toggleOverlay("audio") }
        Row {
            visible: Power.present
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6
            BatteryIcon { anchors.verticalCenter: parent.verticalCenter }
            Txt { anchors.verticalCenter: parent.verticalCenter; text: Power.percent + "%"; size: 13 * bar.k }
        }
        Glyph { text: "󰒓"; onClicked: IslandState.settingsOpen = !IslandState.settingsOpen }
    }
}
