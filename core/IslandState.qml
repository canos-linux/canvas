pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
import "../services"

Singleton {
    id: root
    property string temp: ""
    property string notifApp: ""
    property string notifTitle: ""
    property string notifBody: ""
    property var notifEntry: null
    property string overlay: ""
    property string expandedScreen: ""
    property bool settingsOpen: false
    property string settingsPage: ""
    property bool welcomeOpen: false
    property bool newsOpen: false
    property var toasts: []
    property string settingsFocus: ""      // title of the row that Settings jumps to
    signal settingsSpot(var row)
    property bool shooting: false
    property string launcherPrefix: ""
    property bool locked: false
    property bool lockPreview: false
    // login and unlock: wallpaper first, then island, widgets and dock one after another
    property bool desktopIn: false
    Timer {
        id: enter
        interval: 450
        running: true
        onTriggered: root.desktopIn = true
    }
    onLockedChanged: {
        if (locked) return
        enter.interval = 60
        enter.restart()
    }
    property bool lockSecure: false      // the compositor shows the lock screen on every display
    property bool sleepPending: false
    onLockSecureChanged: {
        if (lockSecure && locked) desktopIn = false
        if (!lockSecure || !sleepPending) return
        sleepGo.interval = 200
        sleepGo.restart()
    }

    // logind waits (delay lock in Power) until this fires
    Timer {
        id: sleepGo
        onTriggered: {
            root.sleepPending = false
            Power.readyToSleep()
        }
    }
    property int launcherRows: 0
    property real centerHeight: 400
    property real panelHeight: 300
    property string btPopName: ""
    property string btPopIcon: ""
    property real btPopBattery: -1
    property string powerAction: ""
    property bool overview: false
    property string clipTab: "clip"
    property string shotMode: "shot"   // region picker: screenshot or screen recording

    // Do not disturb by schedule: night 22–7, school Mon–Fri 8–16
    function dndScheduled() {
        const m = Config.opt.dndSchedule
        if (m === "off") return false
        const d = new Date()
        const h = d.getHours()
        const night = h >= 22 || h < 7
        const school = d.getDay() >= 1 && d.getDay() <= 5 && h >= 8 && h < 16
        return (m === "night" || m === "both") && night || (m === "school" || m === "both") && school
    }

    function openEmoji() {
        if (overlay === "clip" && clipTab === "emoji") { overlay = ""; return }
        clipTab = "emoji"
        if (overlay === "clip") overlay = ""
        overlay = "clip"
    }
    property int timerLeft: 0
    property int timerTotal: 0

    function startTimer(sec) {
        timerTotal = sec
        timerLeft = sec
        countdown.restart()
        Sounds.play("open")
    }

    function stopTimer() {
        countdown.stop()
        timerLeft = 0
    }

    Timer {
        id: countdown
        interval: 1000
        repeat: true
        onTriggered: {
            root.timerLeft--
            if (root.timerLeft <= 0) {
                stop()
                root.timerLeft = 0
                Sounds.play("notif")
                root.notify("Canvas", Lang.t.timerDone, "")
            }
        }
    }

    onOverlayChanged: Sounds.play(overlay !== "" ? "open" : "close")

    // shutdown / restart / logout: Canvas fades out first, then the system takes over (Plymouth)
    // While something must not be interrupted (Store, canos-update) it waits until that is done.
    property string pendingPower: ""
    property bool powerAsked: false
    function power(action) {
        if (powerAction !== "") return
        closeAll()
        pendingPower = action
        powerAsked = true
        guard.running = true
    }

    Process {
        id: guard
        command: ["busctl", "-j", "call", "org.freedesktop.login1", "/org/freedesktop/login1", "org.freedesktop.login1.Manager", "ListInhibitors"]
        stdout: StdioCollector {
            onStreamFinished: {
                let who = ""
                try {
                    // [what, who, why, mode, uid, pid]
                    const b = JSON.parse(text).data[0].find(i => i[3] === "block" && i[0].split(":").indexOf("shutdown") !== -1)
                    if (b) who = b[1]
                } catch (e) {}
                const a = root.pendingPower
                if (a === "") return
                if (who === "") {
                    root.pendingPower = ""
                    root.powerNow(a)
                    return
                }
                guardTimer.restart()
                if (!root.powerAsked) return
                root.powerAsked = false
                root.show(Notifs.addLocal("CanOS", a === "off" ? Lang.t.waitOff : a === "reboot" ? Lang.t.waitReboot : Lang.t.waitLogout, Lang.t.waitWhat.arg(who), [{ id: "cancel", text: Lang.t.cancel, run: () => root.pendingPower = "" }]), true)
            }
        }
    }
    Timer {
        id: guardTimer
        interval: 3000
        onTriggered: if (root.pendingPower !== "") guard.running = true
    }

    function powerNow(action) {
        closeAll()
        settingsOpen = false
        powerAction = action
        Sounds.play("shutdown")
        powerTimer.restart()
    }

    Timer {
        id: powerTimer
        interval: 1300
        onTriggered: {
            const a = root.powerAction
            if (a === "off") Quickshell.execDetached(["systemctl", "poweroff"])
            else if (a === "reboot") Quickshell.execDetached(["systemctl", "reboot"])
            else if (a === "logout") Quickshell.execDetached(["sh", "-c", "if [ -e /run/canvas/greeter-restart ]; then systemctl reboot; else loginctl terminate-session \"$XDG_SESSION_ID\"; fi"])
            // still running after a while (e.g. shutdown blocked): show the desktop again
            powerReset.interval = 15000
            powerReset.restart()
        }
    }

    // preview of the animation without shutting down (canvas powerpreview)
    function powerPreview() {
        if (powerAction !== "") return
        closeAll()
        powerAction = "off"
        powerReset.interval = 3500
        powerReset.restart()
    }

    Timer {
        id: powerReset
        interval: 15000
        onTriggered: root.powerAction = ""
    }

    function flash(kind, ms) {
        temp = kind
        timer.interval = ms
        timer.restart()
    }

    function notify(app, title, body) {
        show(Notifs.add(app, title, body))
    }

    function show(e, always) {
        if (always !== true && (Config.opt.dnd || Gaming.blocksNotifs || dndScheduled()) && !e.urgent) return
        Sounds.play("notif")
        notifEntry = e
        notifApp = e.app
        notifTitle = e.title
        notifBody = e.body
        if (Config.opt.notifPos !== "island" && !Edition.priv) {
            toasts = toasts.concat([e]).slice(-4)
            return
        }
        flash("notif", Config.opt.notifDuration * 1000)
    }

    function closeAll() {
        overlay = ""
        expandedScreen = ""
        overview = false
    }

    function openClipboard() {
        if (overlay === "clip" && clipTab === "clip") { overlay = ""; return }
        clipTab = "clip"
        if (overlay === "clip") overlay = ""
        overlay = "clip"
    }

    function startShot() {
        closeAll()
        shotMode = "shot"
        Sounds.play("shot")
        shotTimer.restart()
    }

    Timer {
        id: shotTimer
        interval: 300
        onTriggered: root.shooting = true
    }

    function startText() {
        closeAll()
        shotMode = "text"
        shotTimer.restart()
    }
    function startPick() {
        closeAll()
        Shots.freeze()
    }
    readonly property color pickedColor: Shots.raw

    // area recording: Canvas' own region picker (slurp did not show up on some NVIDIA setups)
    function startRecordRegion() {
        closeAll()
        shotMode = "record"
        shotTimer.restart()
    }

    function toggleOverlay(name) {
        overlay = overlay === name ? "" : name
    }

    function lock() {
        if (Config.lockOn) locked = true
        else lockPreview = true
    }

    Timer {
        id: timer
        onTriggered: root.temp = ""
    }

    Connections {
        target: Audio
        function onBumped() {
            if (root.temp !== "notif") root.flash("volume", 1600)
        }
    }

    Connections {
        target: Audio
        function onMicBumped() {
            if (root.temp !== "notif") root.flash("mic", 1400)
        }
    }

    Connections {
        target: Auth
        function onActiveChanged() {
            if (Auth.active) root.overlay = "polkit"
            else if (root.overlay === "polkit") root.overlay = ""
        }
    }

    Connections {
        target: Power
        function onPlugged() {
            if (root.temp !== "notif") root.flash("charge", 2800)
        }
        function onWarn(level) {
            if (Config.opt.batteryWarn) root.notify("Canvas", Lang.t.batteryLow.replace("%1", level), level <= 5 ? Lang.t.batteryCritical : Lang.t.batteryPlug)
        }
        function onFull() {
            if (Config.opt.batteryWarn) root.notify("Canvas", Lang.t.batteryFull, "")
        }
        function onSleeping() {
            const lockNow = Config.opt.lockOnSleep && Config.lockOn
            if (lockNow) root.lock()
            root.sleepPending = true
            sleepGo.interval = lockNow && !root.lockSecure ? 3000 : 50
            sleepGo.restart()
        }
    }

    Connections {
        target: Brightness
        function onBumped() {
            if (root.temp !== "notif") root.flash("brightness", 1600)
        }
    }

    Connections {
        target: Bt
        function onDeviceConnected(d) {
            root.btPopName = d.name
            root.btPopIcon = Bt.glyph(d)
            root.btPopBattery = d.batteryAvailable ? d.battery : -1
            if (root.temp !== "notif") root.flash("btdev", 3200)
        }
    }

    Connections {
        target: Recorder
        function onFinished(path) {
            root.notify("Canvas", Lang.t.recSaved, path.replace(Quickshell.env("HOME"), "~"))
        }
    }

    Connections {
        target: Recorder
        function onFailed() {
            root.notify("Canvas", Lang.t.recFailed, "")
        }
    }

    Connections {
        target: Gaming
        function onActiveChanged() {
            root.flash("game", 2200)
        }
    }

    Connections {
        target: Hypr
        function onSwitched() {
            if (root.temp !== "volume" && root.temp !== "notif" && root.temp !== "brightness") root.flash("ws", 1100)
        }
    }
}
