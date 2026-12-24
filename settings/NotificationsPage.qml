import QtQuick
import "../core"
import "../services"
import "../ui"

Column {
    id: page
    width: parent ? parent.width : 400

    SettingRow {
        title: Lang.t.notifPos
        sub: Lang.t.notifPosSub
        Segmented {
            options: [Lang.t.sideLeft, Lang.t.posIsland, Lang.t.sideRight]
            values: ["left", "island", "right"]
            value: Config.opt.notifPos
            onPicked: v => { Config.opt.notifPos = v; IslandState.show(Notifs.add("Canvas", Lang.t.notifTest, Lang.t.notifTestSub), true) }
        }
    }
    SettingRow {
        title: Lang.t.notifTime
        sub: Lang.t.notifDurationSub
        Segmented {
            options: ["3 s", "5 s", "8 s"]
            values: [3, 5, 8]
            value: Config.opt.notifDuration
            onPicked: v => Config.opt.notifDuration = v
        }
    }
    SettingRow {
        title: Lang.t.dnd
        sub: Lang.t.dndSub
        Toggle { checked: Config.opt.dnd; onToggled: v => Config.opt.dnd = v }
    }
    SettingRow {
        title: Lang.t.dndSchedule
        sub: Lang.t.dndScheduleSub
        Segmented {
            options: [Lang.t.off, Lang.t.dndNight, Lang.t.dndSchool, Lang.t.dndBoth]
            values: ["off", "night", "school", "both"]
            value: Config.opt.dndSchedule
            onPicked: v => Config.opt.dndSchedule = v
        }
    }

    Txt { visible: Notifs.later.length > 0; text: Lang.t.notifLater; size: 13; weight: Font.DemiBold; color: Theme.accent; topPadding: 18 }
    Repeater {
        model: Notifs.later
        SettingRow {
            required property var modelData
            title: modelData.title
            sub: modelData.app + "  ·  " + new Date(modelData.at).toLocaleString(Lang.locale, Lang.t.dateShort) + "  " + Qt.formatTime(new Date(modelData.at), Config.timeFmt)
            PillButton { text: Lang.t.remove; onClicked: Notifs.unsnooze(modelData.at) }
        }
    }

    Txt { text: Lang.t.notifPerApp; size: 13; weight: Font.DemiBold; color: Theme.accent; topPadding: 18 }
    Txt { width: parent.width; topPadding: 4; text: Notifs.seen.length > 0 ? Lang.t.notifPerAppSub : Lang.t.notifPerAppNone; size: 12; color: Theme.subtext; wrapMode: Text.WordWrap }
    Repeater {
        model: Notifs.seen
        SettingRow {
            required property string modelData
            title: modelData
            Segmented {
                options: [Lang.t.notifShow, Lang.t.notifQuiet, Lang.t.off]
                values: ["on", "quiet", "off"]
                value: Notifs.modeOf(modelData)
                onPicked: v => Notifs.setMode(modelData, v)
            }
        }
    }
}
