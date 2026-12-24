import QtQuick
import Quickshell
import Quickshell.Widgets
import "../core"
import "../services"
import "../lock"
import "../ui"

Column {
    id: page
    width: parent ? parent.width : 400
    SystemClock { id: clock; precision: SystemClock.Minutes; enabled: page.visible }
    readonly property var looks: [["classic", "Classic"], ["big", "Big"], ["stacked", "Stacked"], ["analog", "Analog"]]

    Grid {
        columns: 2
        spacing: 12
        bottomPadding: 12
        Repeater {
            model: page.looks
            ClippingRectangle {
                id: card
                required property var modelData
                readonly property bool on: Config.opt.lockClock === modelData[0]
                width: (page.width - 12) / 2
                height: width * 0.5
                radius: 18
                color: Theme.night
                border.width: on ? 3 : 0
                border.color: Theme.accent
                contentUnderBorder: true
                Image {
                    anchors.fill: parent
                    source: CurrentTheme.dir !== "" ? "file://" + CurrentTheme.dir + "/lock.png" : ""
                    sourceSize.width: 480
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    opacity: ch.hovered ? 0.75 : 0.55
                    Behavior on opacity { NumberAnimation { duration: Theme.dur(200) } }
                }
                LockClock {
                    readonly property string pos: Config.opt.lockClockPos
                    look: card.modelData[0]
                    now: clock.date
                    unit: 0.27 * Config.opt.lockClockSize
                    align: pos === "left" ? Text.AlignLeft : pos === "right" ? Text.AlignRight : Text.AlignHCenter
                    x: pos === "left" ? 18 : pos === "right" ? parent.width - width - 18 : (parent.width - width) / 2
                    y: (parent.height - height) / 2
                }
                Txt { x: 14; y: parent.height - 26; text: card.modelData[1]; size: 12; weight: Font.DemiBold; color: Theme.onWall }
                HoverHandler { id: ch }
                TapHandler { onTapped: { Sounds.play("click"); Config.opt.lockClock = card.modelData[0] } }
            }
        }
    }

    SettingRow {
        title: Lang.t.lockClockPos
        Segmented {
            options: [Lang.t.sideLeft, Lang.t.center, Lang.t.sideRight]
            values: ["left", "center", "right"]
            value: Config.opt.lockClockPos
            onPicked: v => Config.opt.lockClockPos = v
        }
    }
    SettingRow {
        title: Lang.t.size
        Slider {
            width: 200
            value: (Config.opt.lockClockSize - 0.6) / 0.8
            onMoved: v => Config.opt.lockClockSize = Math.round((0.6 + v * 0.8) * 20) / 20
        }
    }
    SettingRow { title: Lang.t.lockMusic; Toggle { checked: Config.opt.lockMusic; onToggled: v => Config.opt.lockMusic = v } }
    SettingRow { title: Lang.t.lockNotifs; sub: Lang.t.lockNotifsSub; Toggle { checked: Config.opt.lockNotifs; onToggled: v => Config.opt.lockNotifs = v } }
    SettingRow { title: Lang.t.lockWeather; Toggle { checked: Config.opt.lockWeather; onToggled: v => Config.opt.lockWeather = v } }
    SettingRow {
        title: Lang.t.preview
        sub: Lang.t.lockPreviewHint
        PillButton { text: Lang.t.preview; onClicked: IslandState.lockPreview = true }
    }
}
