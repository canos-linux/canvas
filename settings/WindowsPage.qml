import QtQuick
import "../core"
import "../services"
import "../ui"

Column {
    id: page
    width: parent ? parent.width : 400
    readonly property var w: HyprConf.win
    readonly property var presets: [
        { name: "Canvas", v: {} },
        { name: "Soft", v: { round: 22, gaps: 14, border: 1, active: 0.94, inactive: 0.86 } },
        { name: "Sharp", v: { round: 0, gaps: 8, border: 2, active: 1, inactive: 1, shadow: false } },
        { name: "Compact", v: { round: 8, gaps: 4, border: 1, active: 1, inactive: 0.96 } },
        { name: "Clear", v: { round: 14, gaps: 10, border: 0, active: 1, inactive: 1, blur: false } }
    ]

    function set(key, value) {
        const o = Object.assign({}, HyprConf.winOwn)
        o[key] = value
        Config.opt.winStyle = JSON.stringify(o)
    }

    // presets as small pictures of two windows
    Row {
        width: parent.width
        spacing: 10
        bottomPadding: 14
        Repeater {
            model: page.presets
            Item {
                id: pre
                required property var modelData
                readonly property var s: Object.assign({}, HyprConf.winDefaults, modelData.v)
                readonly property bool on: JSON.stringify(s) === JSON.stringify(page.w)
                width: (page.width - 40) / 5
                height: 92
                Rectangle {
                    id: box
                    width: parent.width
                    height: 66
                    radius: 14
                    color: ph.hovered ? Theme.surfaceHigh : Theme.surface
                    border.width: pre.on ? 2 : 0
                    border.color: Theme.accent
                    Behavior on color { ColorAnimation { duration: Theme.dur(150) } }
                    Row {
                        anchors.centerIn: parent
                        spacing: Math.max(2, pre.s.gaps / 2)
                        Repeater {
                            model: 2
                            Rectangle {
                                width: 32
                                height: 38
                                radius: pre.s.round * 0.45
                                color: Theme.alpha(Theme.accent, index === 0 ? pre.s.active * 0.45 : pre.s.inactive * 0.2)
                                border.width: pre.s.border > 0 && index === 0 ? Math.max(1, pre.s.border * 0.7) : 0
                                border.color: Theme.accent
                            }
                        }
                    }
                }
                Txt { anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; text: pre.modelData.name; size: 12; color: pre.on ? Theme.accent : Theme.subtext }
                HoverHandler { id: ph }
                TapHandler { onTapped: { Sounds.play("click"); Config.opt.winStyle = JSON.stringify(pre.modelData.v) } }
            }
        }
    }

    component Num: SettingRow {
        id: num
        property string key: ""
        property real from: 0
        property real to: 1
        property real step: 1
        property string unit: ""
        Row {
            spacing: 12
            Slider {
                anchors.verticalCenter: parent.verticalCenter
                width: 200
                value: (page.w[num.key] - num.from) / (num.to - num.from)
                onMoved: v => page.set(num.key, Math.round((num.from + v * (num.to - num.from)) / num.step) * num.step)
            }
            Txt {
                anchors.verticalCenter: parent.verticalCenter
                width: 48
                horizontalAlignment: Text.AlignRight
                text: num.unit === "%" ? Math.round(page.w[num.key] * 100) + "%" : page.w[num.key] + " px"
                size: 13
                color: Theme.subtext
            }
        }
    }

    Num { title: Lang.t.winRound; key: "round"; to: 28 }
    Num { title: Lang.t.winGaps; key: "gaps"; to: 32 }
    Num { title: Lang.t.winBorder; key: "border"; to: 6 }
    SettingRow {
        title: Lang.t.borderSpin
        sub: Lang.t.borderSpinSub
        Toggle { checked: Config.opt.borderSpin; onToggled: v => { Config.opt.borderSpin = v; HyprConf.save() } }
    }
    SettingRow {
        title: Lang.t.winShadow
        Toggle { checked: page.w.shadow; onToggled: v => page.set("shadow", v) }
    }
    SettingRow {
        title: Lang.t.winBlur
        sub: Lang.t.winBlurSub
        Toggle { checked: page.w.blur; onToggled: v => page.set("blur", v) }
    }
    Num { title: Lang.t.winActive; key: "active"; from: 0.6; to: 1; step: 0.02; unit: "%" }
    Num { title: Lang.t.winInactive; key: "inactive"; from: 0.5; to: 1; step: 0.02; unit: "%" }

    Txt { text: Lang.t.animations; size: 13; weight: Font.DemiBold; color: Theme.accent; topPadding: 18; bottomPadding: 8 }
    Row {
        width: parent.width
        spacing: 10
        bottomPadding: 6
        Repeater {
            model: HyprConf.animStyles
            Rectangle {
                id: an
                required property var modelData
                readonly property bool on: Config.opt.animStyle === modelData.id && Config.opt.animations !== "off"
                width: (page.width - 40) / 5
                height: 84
                radius: 14
                color: ah.hovered ? Theme.surfaceHigh : Theme.surface
                border.width: on ? 2 : 0
                border.color: Theme.accent
                Behavior on color { ColorAnimation { duration: Theme.dur(150) } }
                // little window that shows the style on hover
                Rectangle {
                    id: demo
                    x: (parent.width - width) / 2
                    y: 12
                    width: 42
                    height: 32
                    radius: 7
                    color: Theme.alpha(Theme.accent, 0.5)
                    ParallelAnimation {
                        id: play
                        readonly property int d: 420 * an.modelData.time
                        NumberAnimation { target: demo; property: "scale"; from: an.modelData.id === "slide" || an.modelData.id === "fade" ? 1 : 0.3; to: 1; duration: play.d; easing.type: an.modelData.ease }
                        NumberAnimation { target: demo; property: "opacity"; from: 0; to: 1; duration: play.d }
                        NumberAnimation { target: demo; property: "y"; from: an.modelData.id === "slide" ? 50 : 12; to: 12; duration: play.d; easing.type: an.modelData.ease }
                    }
                }
                Txt { anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 9; text: an.modelData.name; size: 12; color: an.on ? Theme.accent : Theme.text }
                HoverHandler { id: ah; onHoveredChanged: if (hovered) play.restart() }
                TapHandler {
                    onTapped: {
                        Sounds.play("click")
                        if (Config.opt.animations === "off") Config.opt.animations = "normal"
                        Config.opt.animStyle = an.modelData.id
                    }
                }
            }
        }
    }
    SettingRow {
        title: Lang.t.animSpeed
        sub: Lang.t.animSpeedSub
        opacity: Config.opt.animations === "off" ? 0.4 : 1
        Row {
            spacing: 12
            Slider {
                anchors.verticalCenter: parent.verticalCenter
                width: 200
                value: (Theme.tempo - 0.5) / 1.5
                onMoved: v => { Config.opt.animations = "normal"; Config.opt.animSpeed = Math.round((0.5 + v * 1.5) * 10) / 10 }
            }
            Txt { anchors.verticalCenter: parent.verticalCenter; width: 48; horizontalAlignment: Text.AlignRight; text: Theme.tempo.toFixed(1) + "×"; size: 13; color: Theme.subtext }
        }
    }
    SettingRow {
        title: Lang.t.animOffTitle
        sub: Lang.t.animOffSub
        Toggle { checked: Config.opt.animations === "off"; onToggled: v => Config.opt.animations = v ? "off" : "normal" }
    }
}
