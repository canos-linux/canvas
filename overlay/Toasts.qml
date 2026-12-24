import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import "../core"
import "../services"
import "../ui"

// notifications at the top left or right, up to four at once (Settings > Notifications > Position)
LazyLoader {
    active: IslandState.toasts.length > 0

    PanelWindow {
        id: win
        readonly property bool left: Config.opt.notifPos === "left"
        screen: Quickshell.screens.find(s => s.name === Hypr.focusedMonitor) || Quickshell.screens[0]
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "canvas-toasts"
        anchors { top: true; left: win.left; right: !win.left }
        implicitWidth: 400
        implicitHeight: 560
        mask: Region { item: col }

        Column {
            id: col
            x: win.left ? 16 : win.width - width - 16
            y: Config.opt.islandStyle === "bar" ? 38 * Config.opt.islandScale + 14 : 16
            width: 360
            spacing: 10
            move: Transition { NumberAnimation { property: "y"; duration: Theme.dur(260); easing.type: Easing.OutCubic } }

            Repeater {
                model: ScriptModel { values: IslandState.toasts; objectProp: "uid" }
                Rectangle {
                    id: card
                    required property var modelData
                    readonly property var e: modelData
                    readonly property string icon: Notifs.iconSource(e.icon)
                    property real out: 1
                    property bool going: false
                    Component.onCompleted: out = 0
                    function leave() { going = true; out = 1 }
                    Behavior on out { NumberAnimation { duration: Theme.dur(360); easing.type: card.going ? Easing.InCubic : Theme.spring; easing.overshoot: 1 } }
                    onOutChanged: if (going && out === 1) IslandState.toasts = IslandState.toasts.filter(t => t.uid !== e.uid)
                    transform: Translate { x: (win.left ? -1 : 1) * card.out * 390 }
                    width: col.width
                    height: body.implicitHeight + 26
                    radius: 22
                    color: Theme.panel
                    border.width: 1
                    border.color: e.urgent ? Theme.bad : Theme.alpha(Theme.accent, 0.35)

                    Timer {
                        interval: Config.opt.notifDuration * 1000
                        running: !hov.hovered && !card.going && !card.e.urgent
                        onTriggered: card.leave()
                    }
                    HoverHandler { id: hov }
                    TapHandler {
                        onTapped: {
                            if (card.e.hasDefault) Notifs.invoke(card.e.uid, "default")
                            card.leave()
                        }
                    }

                    Item {
                        id: pic
                        x: 16
                        y: 16
                        width: 26
                        height: 26
                        IconImage { anchors.fill: parent; visible: card.icon !== ""; source: card.icon }
                        Icon { anchors.centerIn: parent; visible: card.icon === ""; text: "󰂚"; size: 20; color: Theme.accent; hoverable: false }
                    }
                    Column {
                        id: body
                        anchors.left: pic.right
                        anchors.leftMargin: 14
                        anchors.right: parent.right
                        anchors.rightMargin: 16
                        y: 13
                        spacing: 3
                        Txt { text: card.e.app; size: 11; color: Theme.subtext }
                        Txt { width: parent.width; text: card.e.title; weight: Font.DemiBold; elide: Text.ElideRight }
                        Txt { visible: text !== ""; width: parent.width; text: card.e.body; size: 13; color: Theme.subtext; wrapMode: Text.Wrap; maximumLineCount: 3; elide: Text.ElideRight }
                        Flow {
                            visible: card.e.actions.length > 0
                            width: parent.width
                            topPadding: 6
                            spacing: 6
                            Repeater {
                                model: card.e.actions.slice(0, 3)
                                Pill { implicitHeight: 28; text: modelData.text; onClicked: { Notifs.invoke(card.e.uid, modelData.id); card.leave() } }
                            }
                        }
                    }
                    Icon {
                        visible: hov.hovered
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: 12
                        text: "󰅖"
                        size: 15
                        color: Theme.subtext
                        onClicked: card.leave()
                    }
                }
            }
        }
    }
}
