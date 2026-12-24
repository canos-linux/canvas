pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
import "../core"

// screenshots, text from the screen and the color picker
Singleton {
    id: root
    property string last: ""       // file of the newest screenshot (preview in the corner)
    property bool preview: false
    property string editing: ""    // file that is open in the editor
    property string frozen: ""     // picture of the screens for the color picker
    property string color: ""
    property color raw: "black"

    function capture(geometry) {
        shooter.command = ["sh", "-c", "sleep 0.25; d=\"$(xdg-user-dir PICTURES 2>/dev/null || echo \"$HOME/Pictures\")/Screenshots\"; mkdir -p \"$d\"; f=\"$d/$(date +%Y-%m-%d_%H-%M-%S).png\"; grim -g \"$1\" \"$f\" && wl-copy < \"$f\" && echo \"$f\"", "sh", geometry]
        shooter.running = true
    }
    Process {
        id: shooter
        stdout: StdioCollector {
            onStreamFinished: {
                const f = text.trim()
                if (f === "") return
                root.last = f
                if (Config.opt.shotPreview && !Edition.priv) root.preview = true
                else IslandState.show(Notifs.make("Canvas", Lang.t.shotTitle, Lang.t.shotBody, { icon: f, image: f, local: true, actions: [{ id: "edit", text: Lang.t.shotEdit, run: () => root.edit(f) }] }))
            }
        }
    }

    function edit(file) {
        preview = false
        editing = ""
        editing = file
    }

    function copyFile(f) { Quickshell.execDetached(["sh", "-c", "wl-copy < \"$1\"", "sh", f]) }
    function trash(f) {
        preview = false
        Quickshell.execDetached(["gio", "trash", f])
    }

    // text: bigger and gray first, small screen fonts are read much better that way
    function read(geometry, file) {
        reader.command = ["sh", "-c", `
command -v tesseract >/dev/null || { echo NOTOOL; exit; }
t=$(mktemp --suffix=.png); trap 'rm -f "$t"' EXIT
if [ -n "$2" ]; then cp "$2" "$t"; else sleep 0.25; grim -g "$1" "$t"; fi
magick "$t" -colorspace Gray -resize 300% -unsharp 0x1 "$t" 2>/dev/null
if [ "$(magick "$t" -format '%[fx:mean<0.5]' info: 2>/dev/null)" = 1 ]; then magick "$t" -negate "$t"; fi
l=$(tesseract --list-langs 2>/dev/null | grep -xE 'eng|deu|fra|spa|ita|tur' | paste -sd+)
o=$(tesseract "$t" - -l "\${l:-eng}" --psm 6 2>/dev/null | sed 's/[[:space:]]*$//' | sed -e :a -e '/^\\n*$/{$d;N;ba' -e '}')
[ -n "$o" ] && printf '%s' "$o" | wl-copy && printf 'OK%s' "$o"`, "sh", geometry, file || ""]
        reader.running = true
    }
    Process {
        id: reader
        stdout: StdioCollector {
            onStreamFinished: {
                if (text.startsWith("OK")) IslandState.show(Notifs.add("Canvas", Lang.t.ocrDone, text.slice(2).replace(/\s+/g, " ").slice(0, 160)), true)
                else IslandState.show(Notifs.add("Canvas", text.startsWith("NOTOOL") ? Lang.t.ocrMissing : Lang.t.ocrNone, text.startsWith("NOTOOL") ? "sudo pacman -S tesseract tesseract-data-eng tesseract-data-deu" : ""), true)
            }
        }
    }

    // color picker works on a still picture of the display
    function freeze() {
        freezer.running = false
        freezer.running = true
    }
    Process {
        id: freezer
        command: ["sh", "-c", "sleep 0.3; d=\"$XDG_RUNTIME_DIR/canvas-pick\"; rm -rf \"$d\"; mkdir -p -m 700 \"$d/$1\"; for o in $(hyprctl monitors | sed -n 's/^Monitor \\([^ ]*\\).*/\\1/p'); do grim -o \"$o\" -l 1 \"$d/$1/$o.png\"; done; echo \"$d/$1\"", "sh", String(Date.now())]
        stdout: StdioCollector {
            onStreamFinished: {
                root.frozen = text.trim()
                IslandState.shotMode = "color"
                IslandState.shooting = true
            }
        }
    }

    function format(c) {
        const f = Config.opt.pickerFormat
        const n = [c.r, c.g, c.b].map(v => Math.round(v * 255))
        if (f === "rgb") return "rgb(" + n.join(", ") + ")"
        if (f === "hsl") return "hsl(" + Math.round(Math.max(0, c.hslHue) * 360) + ", " + Math.round(c.hslSaturation * 100) + "%, " + Math.round(c.hslLightness * 100) + "%)"
        return "#" + n.map(v => v.toString(16).padStart(2, "0")).join("")
    }
    function picked(c) {
        color = format(c)
        raw = c
        Quickshell.execDetached(["wl-copy", color])
        IslandState.flash("color", 2600)
        Sounds.play("click")
        done()
    }
    function done() {
        IslandState.shooting = false
        frozen = ""
        Quickshell.execDetached(["sh", "-c", "rm -rf \"$XDG_RUNTIME_DIR/canvas-pick\""])
    }
}
