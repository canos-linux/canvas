import QtQuick
import Quickshell
import Quickshell.Widgets
import "../core"
import "../services"
import "../ui"

Column {
    id: page
    width: parent ? parent.width : 400

    SettingRow {
        title: Lang.t.dockOn
        sub: Lang.t.dockOnSub
        Toggle { checked: Config.opt.dock; onToggled: v => Config.opt.dock = v }
    }
    Column {
        width: parent.width
        opacity: Config.opt.dock ? 1 : 0.4
        enabled: Config.opt.dock
        SettingRow {
            title: Lang.t.dockPos
            Segmented {
                options: [Lang.t.sideLeft, Lang.t.sideBottom, Lang.t.sideRight]
                values: ["left", "bottom", "right"]
                value: Config.opt.dockPos
                onPicked: v => Config.opt.dockPos = v
            }
        }
        SettingRow {
            title: Lang.t.size
            Row {
                spacing: 12
                Slider {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 200
                    value: (Config.opt.dockSize - 28) / 52
                    onMoved: v => Config.opt.dockSize = Math.round((28 + v * 52) / 2) * 2
                }
                Txt { anchors.verticalCenter: parent.verticalCenter; width: 44; horizontalAlignment: Text.AlignRight; text: Config.opt.dockSize + " px"; size: 13; color: Theme.subtext }
            }
        }
        SettingRow {
            title: Lang.t.dockLook
            Segmented {
                options: [Lang.t.dockFloat, Lang.t.dockEdge]
                values: ["float", "edge"]
                value: Config.opt.dockLook
                onPicked: v => Config.opt.dockLook = v
            }
        }
        SettingRow {
            title: Lang.t.dockHide
            sub: Lang.t.dockHideSub
            Segmented {
                options: [Lang.t.never, Lang.t.dockHideWin, Lang.t.always]
                values: ["never", "windows", "always"]
                value: Config.opt.dockHide
                onPicked: v => Config.opt.dockHide = v
            }
        }
        SettingRow {
            title: Lang.t.dockZoom
            sub: Lang.t.dockZoomSub
            Toggle { checked: Config.opt.dockZoom; onToggled: v => Config.opt.dockZoom = v }
        }
        SettingRow {
            title: Lang.t.dockRunning
            sub: Lang.t.dockRunningSub
            Toggle { checked: Config.opt.dockRunning; onToggled: v => Config.opt.dockRunning = v }
        }
        SettingRow {
            title: Lang.t.dockAppsButton
            Toggle { checked: Config.opt.dockApps; onToggled: v => Config.opt.dockApps = v }
        }
        SettingRow {
            visible: Quickshell.screens.length > 1
            height: visible ? 66 : 0
            title: Lang.t.dockAll
            Toggle { checked: Config.opt.dockAll; onToggled: v => Config.opt.dockAll = v }
        }

        Txt { text: Lang.t.dockPinned; size: 13; weight: Font.DemiBold; color: Theme.accent; topPadding: 18; bottomPadding: 8 }
        Field {
            id: find
            width: parent.width
            placeholder: Lang.t.dockFind
        }
        Item { width: 1; height: 8 }
        Repeater {
            model: {
                const q = find.text.trim().toLowerCase()
                const all = DesktopEntries.applications.values.filter(e => !e.noDisplay)
                const pinned = Apps.pins.map(id => all.find(e => e.id === id)).filter(e => e)
                if (q === "") return pinned
                return all.filter(e => e.name.toLowerCase().indexOf(q) !== -1).slice(0, 8)
            }
            Rectangle {
                id: line
                required property var modelData
                required property int index
                readonly property int at: Apps.pins.indexOf(modelData.id)
                width: page.width
                height: 44
                radius: 14
                color: lh.hovered ? Theme.surface : "transparent"
                HoverHandler { id: lh }
                Row {
                    x: 10
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 12
                    IconImage { implicitSize: 26; source: Quickshell.iconPath(line.modelData.icon, "application-x-executable") }
                    Txt { anchors.verticalCenter: parent.verticalCenter; text: line.modelData.name }
                }
                Row {
                    anchors.right: parent.right
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 16
                    Icon { visible: line.at > 0; text: "󰁝"; size: 17; color: Theme.subtext; onClicked: Apps.move(line.modelData.id, line.at - 1) }
                    Icon { visible: line.at !== -1 && line.at < Apps.pins.length - 1; text: "󰁅"; size: 17; color: Theme.subtext; onClicked: Apps.move(line.modelData.id, line.at + 1) }
                    Icon { text: line.at !== -1 ? "󰅖" : "󰐃"; size: 17; color: Theme.accent; onClicked: line.at !== -1 ? Apps.unpin(line.modelData.id) : Apps.pin(line.modelData.id) }
                }
            }
        }
    }
}
