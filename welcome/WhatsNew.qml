import QtQuick
import Quickshell
import Quickshell.Io
import "../core"
import "../services"
import "../ui"

// once after an update: what is new, with buttons to try it right away
Scope {
    id: root
    property string version: ""

    FileView {
        path: Quickshell.shellDir + "/VERSION"
        onLoaded: { root.version = text().trim(); later.start() }
    }
    // new installations see the welcome window instead
    Connections {
        target: Config.opt
        function onWelcomeDoneChanged() { if (Config.opt.welcomeDone) Config.opt.seenVersion = root.version }
    }
    Timer {
        id: later
        interval: 2500
        onTriggered: {
            if (Edition.priv || Quickshell.env("USER") === "liveuser" || !Config.opt.welcomeDone || root.version === "") return
            // small fixes (1.2.1) do not open it again
            if (Config.opt.seenVersion.split(".").slice(0, 2).join(".") !== root.version.split(".").slice(0, 2).join(".")) IslandState.newsOpen = true
            else Config.opt.seenVersion = root.version
        }
    }

    LazyLoader {
        active: IslandState.newsOpen

        FloatingWindow {
            id: win
            title: Lang.t.newsTitle
            implicitWidth: 860
            implicitHeight: 660
            color: Theme.base
            onVisibleChanged: if (!visible) { Config.opt.seenVersion = root.version; IslandState.newsOpen = false }

            readonly property var items: [
                { icon: "󰖙", title: Lang.t.newsLight, sub: Lang.t.newsLightSub, on: Theme.light, go: () => Config.opt.colorMode = Theme.light ? "dark" : "light" },
                { icon: "󰇄", title: Lang.t.newsDock, sub: Lang.t.newsDockSub, on: Config.opt.dock, go: () => Config.opt.dock = !Config.opt.dock, more: "dock" },
                { icon: "󰖯", title: Lang.t.newsWindows, sub: Lang.t.newsWindowsSub, more: "windows" },
                { icon: "󱂬", title: Lang.t.newsIsland, sub: Lang.t.newsIslandSub, more: "island" },
                { icon: "󰌾", title: Lang.t.newsLock, sub: Lang.t.newsLockSub, more: "lock" },
                { icon: "󰕮", title: Lang.t.newsOverview, sub: Lang.t.newsOverviewSub, go: () => IslandState.overview = true },
                { icon: "󰹑", title: Lang.t.newsShot, sub: Lang.t.newsShotSub, go: () => IslandState.startShot() },
                { icon: "󰖲", title: Lang.t.newsWidgets, sub: Lang.t.newsWidgetsSub, more: "widgets" },
                { icon: "󰂚", title: Lang.t.newsNotifs, sub: Lang.t.newsNotifsSub, more: "notifications" },
                { icon: "󰌌", title: Lang.t.newsKeys, sub: Lang.t.newsKeysSub, more: "shortcuts" },
                { icon: "󰁹", title: Lang.t.newsPower, sub: Lang.t.newsPowerSub, more: "power" },
                { icon: "󰏖", title: Lang.t.newsStore, sub: Lang.t.newsStoreSub, go: () => Store.open = true }
            ]

            Column {
                x: 32
                y: 26
                Txt { text: Lang.t.newsTitle; size: 28; weight: Font.Bold }
                Txt { text: "Canvas " + root.version; size: 14; color: Theme.accent; weight: Font.DemiBold }
            }
            Flickable {
                anchors.fill: parent
                anchors.margins: 32
                anchors.topMargin: 100
                anchors.bottomMargin: 80
                contentHeight: cards.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                Grid {
                    id: cards
                    width: parent.width
                    columns: 2
                    spacing: 12
                    Repeater {
                        model: win.items
                        Rectangle {
                            id: card
                            required property var modelData
                            required property int index
                            width: (cards.width - 12) / 2
                            height: 128
                            radius: 20
                            color: Theme.surface
                            opacity: 0
                            transform: Translate { id: rise; y: 24 }
                            SequentialAnimation {
                                running: true
                                PauseAnimation { duration: Theme.dur(60 + card.index * 45) }
                                ParallelAnimation {
                                    NumberAnimation { target: card; property: "opacity"; to: 1; duration: Theme.dur(300) }
                                    NumberAnimation { target: rise; property: "y"; to: 0; duration: Theme.dur(420); easing.type: Easing.OutCubic }
                                }
                            }
                            Icon { x: 18; y: 18; text: card.modelData.icon; size: 26; color: Theme.accent; hoverable: false }
                            Column {
                                x: 60
                                y: 16
                                width: parent.width - 76
                                spacing: 3
                                Txt { width: parent.width; text: card.modelData.title; size: 15; weight: Font.DemiBold; elide: Text.ElideRight }
                                Txt { width: parent.width; text: card.modelData.sub; size: 12; color: Theme.subtext; wrapMode: Text.WordWrap; maximumLineCount: 3; elide: Text.ElideRight }
                            }
                            Row {
                                anchors.right: parent.right
                                anchors.bottom: parent.bottom
                                anchors.margins: 12
                                spacing: 6
                                Pill { visible: card.modelData.more !== undefined; implicitHeight: 28; text: Lang.t.settings; onClicked: Actions.openSettings(card.modelData.more) }
                                Pill { visible: card.modelData.go !== undefined; implicitHeight: 28; primary: true; text: card.modelData.on ? Lang.t.newsOff : Lang.t.newsTry; onClicked: card.modelData.go() }
                            }
                        }
                    }
                }
            }
            Pill {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 24
                implicitHeight: 40
                primary: true
                text: Lang.t.newsDone
                onClicked: { Config.opt.seenVersion = root.version; IslandState.newsOpen = false }
            }
        }
    }
}
