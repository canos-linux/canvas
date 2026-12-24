import QtQuick
import "../core"
import "../ui"

Item {
    id: row
    property string title: ""
    property string sub: ""
    default property alias control: holder.data
    width: parent ? parent.width : 400
    height: 66
    // found with the search: scroll there and light up for a moment
    readonly property bool hit: visible && title !== "" && title === IslandState.settingsFocus
    onHitChanged: if (hit) spot.restart()
    Component.onCompleted: if (hit) spot.restart()
    Rectangle {
        id: glowBox
        anchors.fill: parent
        anchors.leftMargin: -14
        anchors.rightMargin: -14
        radius: 16
        color: Theme.accent
        opacity: 0
    }
    SequentialAnimation {
        id: spot
        PauseAnimation { duration: 60 }
        ScriptAction { script: { IslandState.settingsFocus = ""; IslandState.settingsSpot(row) } }
        NumberAnimation { target: glowBox; property: "opacity"; to: 0.28; duration: 220 }
        PauseAnimation { duration: 700 }
        NumberAnimation { target: glowBox; property: "opacity"; to: 0; duration: 700 }
    }

    Column {
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        anchors.right: holder.left
        anchors.rightMargin: 16
        spacing: 2
        Txt {
            width: parent.width
            elide: Text.ElideRight
            text: row.title
            size: 15
            weight: Font.DemiBold
        }
        Txt {
            visible: text !== ""
            width: parent.width
            text: row.sub
            size: 12
            color: Theme.subtext
            wrapMode: Text.WordWrap
        }
    }

    Item {
        id: holder
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        width: childrenRect.width
        height: childrenRect.height
    }

    Rectangle {
        anchors.bottom: parent.bottom
        width: parent.width
        height: 1
        color: Theme.alpha(Theme.text, 0.06)
    }
}
