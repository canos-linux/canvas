pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
import "../core"

Singleton {
    id: root
    property var touchpads: []
    property bool ready: false
    // window look: only values that differ from the user's settings.lua are written
    readonly property var winDefaults: ({ round: 14, gaps: 12, border: 2, shadow: true, blur: true, active: 0.96, inactive: 0.9 })
    readonly property var winOwn: { try { return JSON.parse(Config.opt.winStyle) || {} } catch (e) { return {} } }
    readonly property var win: Object.assign({}, winDefaults, winOwn)
    readonly property var animStyles: [
        { id: "bouncy", name: "Bouncy", time: 1, ease: Easing.OutBack },
        { id: "smooth", name: "Smooth", time: 1.3, ease: Easing.OutCubic },
        { id: "snappy", name: "Snappy", time: 0.6, ease: Easing.OutExpo },
        { id: "fade", name: "Fade", time: 1, ease: Easing.OutQuad },
        { id: "slide", name: "Slide", time: 1, ease: Easing.OutCubic }
    ]

    function windowLua() {
        const o = winOwn
        let g = [], d = []
        if (o.gaps !== undefined) g.push("gaps_in = " + Math.round(o.gaps / 2) + ", gaps_out = " + Math.round(o.gaps))
        if (o.border !== undefined) g.push("border_size = " + Math.round(o.border))
        if (o.round !== undefined) d.push("rounding = " + Math.round(o.round))
        if (o.active !== undefined) d.push("active_opacity = " + o.active.toFixed(2))
        if (o.inactive !== undefined) d.push("inactive_opacity = " + o.inactive.toFixed(2))
        if (o.shadow !== undefined) d.push("shadow = { enabled = " + (o.shadow === true) + " }")
        if (o.blur !== undefined) d.push("blur = { enabled = " + (o.blur === true) + " }")
        let l = ""
        if (g.length || d.length) l += "hl.config({ general = { " + g.join(", ") + " }, decoration = { " + d.join(", ") + " } })\n"
        const st = Config.opt.animStyle, k = Theme.tempo
        if (Config.opt.animations === "off") return l + "hl.config({ animations = { enabled = false } })\n"
        if (st === "bouncy" && k === 1) return l
        const sp = v => (v / k).toFixed(2)
        const curve = { bouncy: "{0.34, 1.56}, {0.64, 1}", smooth: "{0.22, 1}, {0.36, 1}", snappy: "{0.16, 1}, {0.3, 1}", fade: "{0.25, 1}, {0.5, 1}", slide: "{0.22, 1}, {0.36, 1}" }[st] || "{0.25, 1}, {0.5, 1}"
        const base = { bouncy: 4, smooth: 6, snappy: 2.6, fade: 4, slide: 5 }[st] || 4
        const winStyle = { bouncy: "popin 80%", smooth: "popin 92%", snappy: "popin 90%", fade: "popin 98%", slide: "slide" }[st]
        const wsStyle = { bouncy: "slide", smooth: "slidefade 30%", snappy: "slide", fade: "fade", slide: "slidevert" }[st]
        l += 'hl.curve("canvas", { type = "bezier", points = { ' + curve + " } })\n"
        l += 'hl.curve("canvasSoft", { type = "bezier", points = { {0.25, 1}, {0.5, 1} } })\n'
        const a = (leaf, v, c, style) => 'hl.animation({ leaf = "' + leaf + '", enabled = true, speed = ' + sp(v) + ', bezier = "' + c + '"' + (style ? ', style = "' + style + '"' : "") + " })\n"
        l += a("windows", base, "canvas", winStyle) + a("windowsMove", base, "canvasSoft", "slide") + a("workspaces", base + 1, "canvasSoft", wsStyle) + a("fade", base, "canvasSoft") + a("border", base * 2, "canvasSoft")
        return l
    }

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
        l += windowLua()
        // the editor shows true colors
        l += 'hl.window_rule({ name = "canvas-editor", match = { class = "org.quickshell", title = "(Edit screenshot|Screenshot bearbeiten)" }, opaque = true, opacity = "1 override 1 override" })\n'
        l += 'hl.layer_rule({ name = "canvas-dock-blur", match = { namespace = "canvas-(dock|toasts)" }, blur = true, ignore_alpha = 0.2 })\n'
        // Canvas windows open on the main display, not where the mouse is
        if (Displays.mainName !== "") {
            const names = [Lang.en, Lang.de].map(t => [t.settingsTitle, t.welcomeTitle, t.newsTitle].join("|")).join("|")
            l += 'hl.window_rule({ name = "canvas-main-display", match = { class = "org.quickshell", title = "(Canvas Store|' + names + ')" }, monitor = "' + Displays.mainName + '" })\n'
        }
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
        function onWinStyleChanged() { root.save() }
        function onAnimStyleChanged() { root.save() }
        function onAnimSpeedChanged() { root.save() }
        function onAnimationsChanged() { root.save() }
    }

    Connections {
        target: Theme
        function onBaseChanged() { root.save() }
        function onAccentChanged() { root.save() }
        function onAccent2Changed() { root.save() }
    }

    Connections {
        target: Displays
        function onMainNameChanged() { root.save() }
    }

    Connections {
        target: Cursor
        function onActiveChanged() { root.save() }
    }
}
