import QtQuick
import "../core"
import "../services"
import "../ui"

Column {
    width: parent ? parent.width : 400

    component Head: Txt {
        size: 13
        weight: Font.DemiBold
        color: Theme.accent
        topPadding: 14
    }

    Head { text: Lang.t.powerDisplay; topPadding: 0 }
    SettingRow {
        title: Lang.t.screenOff
        sub: Lang.t.screenOffSub
        Segmented {
            options: [Lang.t.never, "5 min", "10 min", "30 min"]
            values: [0, 5, 10, 30]
            value: Config.opt.screenOff
            onPicked: v => Config.opt.screenOff = v
        }
    }
    SettingRow {
        title: Lang.t.idleLock
        sub: Lang.t.idleLockSub
        opacity: Config.lockOn ? 1 : 0.4
        Segmented {
            options: [Lang.t.off, "5 min", "10 min"]
            values: [0, 5, 10]
            value: Config.opt.idleLock
            onPicked: v => Config.opt.idleLock = v
        }
    }

    Head { text: Lang.t.powerSleep }
    SettingRow {
        visible: Power.present
        title: Lang.t.sleepBattery
        sub: Lang.t.sleepSub
        Segmented {
            options: [Lang.t.never, "15 min", "30 min", "60 min"]
            values: [0, 15, 30, 60]
            value: Config.opt.sleepBattery
            onPicked: v => Config.opt.sleepBattery = v
        }
    }
    SettingRow {
        title: Power.present ? Lang.t.sleepAc : Lang.t.sleepDesktop
        sub: Power.present ? "" : Lang.t.sleepSub
        Segmented {
            options: [Lang.t.never, "30 min", "1 h", "2 h"]
            values: [0, 30, 60, 120]
            value: Config.opt.sleepAc
            onPicked: v => Config.opt.sleepAc = v
        }
    }
    SettingRow {
        visible: Power.present
        title: Lang.t.lidSleep
        sub: Lang.t.lidSleepSub
        Toggle { checked: Config.opt.lidSleep; onToggled: v => Config.opt.lidSleep = v }
    }
    SettingRow {
        title: Lang.t.lockOnSleep
        sub: Lang.t.lockOnSleepSub
        opacity: Config.lockOn ? 1 : 0.4
        Toggle { checked: Config.opt.lockOnSleep; onToggled: v => Config.opt.lockOnSleep = v }
    }

    Head { text: Lang.t.powerSaving }
    SettingRow {
        visible: Power.present
        title: Lang.t.batteryWarn
        sub: Lang.t.batteryWarnSub
        Toggle { checked: Config.opt.batteryWarn; onToggled: v => Config.opt.batteryWarn = v }
    }
    SettingRow {
        title: Lang.t.borderSpin
        sub: Lang.t.borderSpinSub
        Toggle { checked: Config.opt.borderSpin; onToggled: v => { Config.opt.borderSpin = v; HyprConf.save() } }
    }
}
