pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
import "../core"

// Looks for updates once a day and tells the user; installing always happens in canos-update.
Singleton {
    id: root
    property int count: -1        // -1 not checked yet, -2 the check failed
    property bool checking: false
    property bool restart: false  // a new kernel or login screen waits for a restart
    property bool quiet: false
    property double last: 0
    readonly property string statePath: Quickshell.env("HOME") + "/.local/state/canvas/updates.json"
    readonly property bool automatic: Config.opt.updateCheck && !Edition.priv && Quickshell.env("USER") !== "liveuser"

    function check(silent) {
        if (checking) return
        quiet = silent === true
        checking = true
        proc.command = ["sh", "-c", script, "sh", "full"]
        proc.running = true
    }

    function run() {
        Quickshell.execDetached(["env", "LANG=" + (Lang.code === "de" ? "de_AT.UTF-8" : "en_US.UTF-8"), "LANGUAGE=" + Lang.code, "LC_MESSAGES=", "LC_ALL=", "kitty", "--title", "CanOS Update", "-e", "canos-update"])
    }

    // checkupdates: 0 = updates, 2 = none, everything else = failed (e.g. offline)
    readonly property string script: `
[ -d "/usr/lib/modules/$(uname -r)" ] && [ ! -e /run/canvas/greeter-restart ] || echo RESTART
[ "$1" = full ] || exit 0
p=$(checkupdates 2>/dev/null); r=$?
[ $r = 0 ] || [ $r = 2 ] || { echo COUNT -2; exit; }
f=$(command -v flatpak >/dev/null && flatpak remote-ls --updates 2>/dev/null)
echo COUNT $(printf '%s\\n%s\\n' "$p" "$f" | grep -c .)`

    Process {
        id: proc
        stdout: StdioCollector {
            onStreamFinished: {
                root.checking = false
                root.restart = text.indexOf("RESTART") !== -1
                const m = text.match(/COUNT (-?\d+)/)
                if (!m) return
                const n = parseInt(m[1])
                // an automatic check without internet must not hide what is already known
                if (n === -2 && root.quiet) return
                root.count = n
                if (n === -2) return
                root.last = Date.now()
                save.running = true
                if (root.quiet && n > 0)
                    IslandState.show(Notifs.addLocal("CanOS", Lang.t.updatesAvail.arg(n), Lang.t.updatesNotif, [{ id: "update", text: Lang.t.updatesRun, run: () => root.run() }]))
            }
        }
    }

    Process {
        id: save
        command: ["sh", "-c", "mkdir -p \"$(dirname \"$1\")\" && printf '%s' \"$2\" > \"$1\"", "sh", root.statePath, JSON.stringify({ last: root.last, count: root.count })]
    }

    FileView {
        path: root.statePath
        onLoaded: {
            try {
                const d = JSON.parse(text())
                root.last = d.last || 0
                if (root.count === -1) root.count = d.count
            } catch (e) {}
        }
    }

    // restart hint right after the start (without a network check)
    Component.onCompleted: {
        proc.command = ["sh", "-c", script, "sh", "local"]
        proc.running = true
    }

    Timer {
        id: first
        interval: 120000
        running: root.automatic
        onTriggered: daily.look()
    }
    Timer {
        id: daily
        interval: 15 * 60000
        repeat: true
        running: root.automatic
        onTriggered: look()
        function look() {
            if (!Net.connected || Gaming.active || root.checking || Date.now() - root.last < 24 * 3600000) return
            metered.running = true
        }
    }

    // phone hotspot & co: do not use up the data plan
    Process {
        id: metered
        command: ["sh", "-c", "LC_ALL=C nmcli -t -f GENERAL.METERED dev show 2>/dev/null | grep -q ':yes'"]
        onExited: code => { if (code !== 0) root.check(true) }
    }
}
