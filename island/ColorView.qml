import QtQuick
import "../core"
import "../services"
import "../ui"

Item {
    Row {
        anchors.centerIn: parent
        spacing: 12
        Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 24; height: 24; radius: 12; color: IslandState.pickedColor; border.width: 1; border.color: Theme.alpha(Theme.text, 0.3) }
        Txt { anchors.verticalCenter: parent.verticalCenter; text: Shots.color; size: 15; weight: Font.DemiBold }
        Txt { anchors.verticalCenter: parent.verticalCenter; text: Lang.t.copied; size: 13; color: Theme.subtext }
    }
}
