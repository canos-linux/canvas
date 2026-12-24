pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
import "../core"

Singleton {
    id: root
    property var touchpads: []
    property bool ready: false
    readonly property string hypr: Quickshell.env("HOME") + "/.config/hypr"

    function lua() {
        const o = Config.opt
        const de = o.language === "de"
        let l = "-- Written by Canvas Settings\n"
        l += 'hl.env("LANG", "' + (de ? "de_AT.UTF-8" : "en_US.UTF-8") + '")\n'
        l += 'hl.window_rule({ name = "canos-no-auto-maximize", match = { class = ".*" }, suppress_event = "maximize" })\n'
        l += 'hl.env("LANGUAGE", "' + (de ? "de_AT:de" : "en_US:en") + '")\n'
        l += "hl.config({ input = { sensitivity = " + o.mouseSpeed.toFixed(2)
        if (o.kbLayouts !== "") l += ', kb_layout = "' + o.kbLayouts + '", kb_variant = ""'
        l += ", touchpad = { tap_to_click = " + o.tapToClick + ", natural_scroll = " + o.naturalScroll + ", disable_while_typing = " + o.typingBlock + " } } })\n"
        // no Hyprland wallpaper/logo when Canvas is not running (e.g. during shutdown): theme color instead
        l += 'hl.config({ misc = { disable_hyprland_logo = true, disable_splash_rendering = true, force_default_wallpaper = 0, mouse_move_enables_dpms = true, key_press_enables_dpms = true, background_color = "rgb(' + String(Theme.base).replace("#", "").slice(-6) + ')" } })\n'
        l += 'hl.env("XCURSOR_THEME", "' + Cursor.active + '")\n'
        l += 'hl.env("XCURSOR_SIZE", "24")\n'
        // window borders follow the theme color
        const hex = c => String(c).replace("#", "").slice(-6)
        l += 'hl.config({ general = { col = { active_border = { colors = { "rgba(' + hex(Theme.accent) + 'ee)", "rgba(' + hex(Theme.accent2) + 'ee)" }, angle = 45 }, inactive_border = "rgba(' + hex(Theme.surface) + '88)" } } })\n'
        // the turning border redraws the screen all the time, also when nothing happens
        if (!o.borderSpin) l += 'hl.animation({ leaf = "borderangle", enabled = false })\n'
        for (const t of touchpads) l += 'hl.device({ name = "' + t + '", sensitivity = ' + o.touchpadSpeed.toFixed(2) + " })\n"
        return l
    }

    readonly property string binds: Shortcuts.lua()
    onBindsChanged: bindsTimer.restart()

    // Hyprland reloads by itself when the file changes
    Timer {
        id: bindsTimer
        interval: 200
        running: true
        onTriggered: {
            if (bindsProc.running) return restart()
            bindsProc.command = ["sh", "-c", 'mkdir -p "$1/config"; printf "%s" "$2" | cmp -s "$1/config/canvas-binds.lua" - || printf "%s" "$2" > "$1/config/canvas-binds.lua"; grep -q "config/canvas-binds" "$1/hyprland.lua" || printf "\\npcall(require, \\"config/canvas-binds\\")\\n" >> "$1/hyprland.lua"', "sh", root.hypr, root.binds]
            bindsProc.running = true
        }
    }
    Process { id: bindsProc }

    function save() {
        if (ready) saveTimer.restart()
    }

    Timer {
        id: saveTimer
        interval: 250
        onTriggered: {
            const code = root.lua()
            const de = Config.opt.language === "de"
            apply.command = ["sh", "-c", 'mkdir -p "$1/config"; printf "%s" "$2" | cmp -s "$1/config/canvas.lua" - && same=1 || printf "%s" "$2" > "$1/config/canvas.lua"; grep -qF "config/canvas\\"" "$1/hyprland.lua" || printf "\\npcall(require, \\"config/canvas\\")\\n" >> "$1/hyprland.lua"; [ -n "$same" ] && exit 0; hyprctl eval "$2" >/dev/null; env LANG="$3" LANGUAGE="$4" dbus-update-activation-environment --systemd LANG LANGUAGE 2>/dev/null; true', "sh", root.hypr, code, de ? "de_AT.UTF-8" : "en_US.UTF-8", de ? "de_AT:de" : "en_US:en"]
            apply.running = true
        }
    }

    Process {
        id: apply
    }

    Process {
        running: true
        command: ["hyprctl", "devices", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.touchpads = JSON.parse(text).mice.filter(m => /touchpad|trackpad/i.test(m.name)).map(m => m.name)
                } catch (e) {}
                root.ready = true
                root.save()
            }
        }
    }

    Connections {
        target: Config.opt
        function onLanguageChanged() { root.save() }
    }

    Connections {
        target: Theme
        function onBaseChanged() { root.save() }
        function onAccentChanged() { root.save() }
        function onAccent2Changed() { root.save() }
    }

    Connections {
        target: Cursor
        function onActiveChanged() { root.save() }
    }
}
