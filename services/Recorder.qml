pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
import "../core"

Singleton {
    id: root
    property bool active: false
    property int seconds: 0
    property string file: ""
    readonly property string time: Math.floor(seconds / 60) + ":" + String(seconds % 60).padStart(2, "0")
    signal finished(string path)
    signal failed()

    function start(region) {
        if (proc.running) return
        if (region) {
            IslandState.startRecordRegion()
            return
        }
        startGeometry("")
    }

    function startGeometry(geom) {
        if (proc.running) return
        file = ""
        seconds = 0
        proc.command = ["sh", "-c", `
dir="$HOME/Videos/Recordings"; mkdir -p "$dir"
f="$dir/Recording_$(date +%Y-%m-%d_%H-%M-%S).mp4"
set -- -f "$f" -c libx264 -p preset=veryfast -p crf=23
if [ -n "$GEOM" ]; then set -- "$@" -g "$GEOM"; else set -- "$@" -o "$MON"; fi
if [ "$AUDIO" = 1 ]; then s=$(pactl get-default-sink 2>/dev/null); [ -n "$s" ] && set -- "$@" --audio="$s.monitor"; fi
echo "FILE:$f"
exec wf-recorder "$@"`]
        proc.environment = { GEOM: geom, AUDIO: Config.opt.recordAudio ? "1" : "0", MON: Hypr.focusedMonitor }
        proc.running = true
    }

    function stop() {
        if (proc.running) Quickshell.execDetached(["pkill", "-INT", "-x", "wf-recorder"])
    }

    function toggle(region) {
        if (proc.running) stop()
        else start(region)
    }

    Process {
        id: proc
        stdout: SplitParser {
            onRead: data => {
                if (data.startsWith("FILE:")) {
                    root.file = data.slice(5)
                    root.active = true
                    Sounds.play("record")
                }
            }
        }
        stderr: StdioCollector {
            onStreamFinished: if (text.trim() !== "") console.warn("recorder:", text.trim().split("\n").slice(-6).join(" | "))
        }
        onRunningChanged: {
            if (!running) {
                const was = root.active
                root.active = false
                if (was && root.file !== "") {
                    verify.running = true
                }
            }
        }
    }

    // wf-recorder can stop without a (complete) file: check before saying "saved"
    Process {
        id: verify
        command: ["sh", "-c", "[ \"$(stat -c %s \"$1\" 2>/dev/null || echo 0)\" -gt 1024 ] && exit 0; rm -f \"$1\"; exit 1", "sh", root.file]
        onExited: code => {
            Sounds.play(code === 0 ? "record" : "error")
            if (code === 0) root.finished(root.file)
            else root.failed()
        }
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.active
        onTriggered: root.seconds++
    }
}
