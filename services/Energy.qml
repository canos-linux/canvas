pragma Singleton
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import "../core"

// Saving power: display off, automatic sleep, laptop lid.
// Waking the displays is done by Hyprland itself (misc.*_enables_dpms in canvas.lua).
Singleton {
    id: root
    readonly property bool managed: !Edition.priv && Quickshell.env("USER") !== "liveuser"
    readonly property bool onBattery: Power.present && !Power.charging
    // no automatic sleep while something is running
    readonly property bool working: Media.playing || Recorder.active || Store.busy !== "" || IslandState.timerLeft > 0
    // behind the lock screen the display goes off after a minute
    readonly property int offAfter: !managed || Config.opt.screenOff <= 0 ? 0 : IslandState.locked ? 60 : Config.opt.screenOff * 60
    readonly property int sleepAfter: !managed ? 0 : (onBattery ? Config.opt.sleepBattery : Config.opt.sleepAc) * 60
    property bool sleepWaiting: false
    property bool dark: false   // displays are off

    function display(on) {
        dark = !on
        Quickshell.execDetached(["hyprctl", "dispatch", 'hl.dsp.dpms({ action = "' + (on ? "on" : "off") + '" })'])
    }

    function sleepNow() {
        sleepWaiting = working
        if (!working) Quickshell.execDetached(["systemctl", "suspend"])
    }

    onWorkingChanged: if (!working && sleepWaiting) sleepNow()

    // Recreated when a value changes: IdleMonitor does not pick up later changes reliably.
    Instantiator {
        model: root.offAfter > 0 ? [root.offAfter] : []
        delegate: IdleMonitor {
            required property int modelData
            timeout: modelData
            respectInhibitors: true
            onIsIdleChanged: root.display(!isIdle)
        }
    }

    Instantiator {
        model: root.sleepAfter > 0 ? [root.sleepAfter] : []
        delegate: IdleMonitor {
            required property int modelData
            timeout: modelData
            respectInhibitors: true
            onIsIdleChanged: {
                if (isIdle) root.sleepNow()
                else root.sleepWaiting = false
            }
        }
    }

    // logind sleeps when the lid closes; "stay on" blocks that as long as Canvas runs
    Process {
        running: root.managed && Power.present && !Config.opt.lidSleep
        stdinEnabled: true
        command: ["systemd-inhibit", "--what=handle-lid-switch", "--mode=block", "--who=Canvas", "--why=Laptop stays on with the lid closed", "cat"]
    }
}
