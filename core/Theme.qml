pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
import "../services"

Singleton {
    id: root
    property color base: "#0f0d12"
    property color surface: "#201f24"
    property color surfaceHigh: "#2b292e"
    property color text: "#e6e1e7"
    property color subtext: "#cac4d1"
    property color accent: "#cdbdff"
    property color accent2: "#a897e0"
    property string font: "Google Sans Flex"
    property string iconFont: "Iosevka Nerd Font Propo"

    // light mode: Settings, the tile, or by time of day
    readonly property bool light: Config.opt.colorMode === "light" || Config.opt.colorMode === "auto" && dayTime
    readonly property bool dayTime: hourClock.hours >= 7 && hourClock.hours < 19
    SystemClock { id: hourClock; precision: SystemClock.Hours }
    // errors and warnings; on the wallpaper (which stays the same) text is always bright
    readonly property color bad: light ? "#c03a3a" : "#ff7a7a"
    property color onWall: "#f1ecf5"
    property color wallAccent: accent
    property color night: "#0f0d12"
    property var palette: null
    onLightChanged: usePalette()

    // animations: tempo 0.5 (calm) … 2 (quick); "fast" is from older versions
    readonly property real tempo: Config.opt.animations === "fast" ? 1.7 : Math.max(0.3, Config.opt.animSpeed)
    property real speed: Config.opt.animations === "off" ? 0 : 1 / tempo
    readonly property int spring: Config.opt.animStyle === "bouncy" ? Easing.OutBack : Config.opt.animStyle === "snappy" ? Easing.OutExpo : Easing.OutCubic
    property color panel: Config.opt.glass ? alpha(base, Config.opt.glassOpacity) : base
    property color card: Config.opt.glass ? alpha(surface, 0.55) : surface

    Behavior on base { ColorAnimation { duration: 600 } }
    Behavior on surface { ColorAnimation { duration: 600 } }
    Behavior on surfaceHigh { ColorAnimation { duration: 600 } }
    Behavior on text { ColorAnimation { duration: 600 } }
    Behavior on subtext { ColorAnimation { duration: 600 } }
    Behavior on accent { ColorAnimation { duration: 600 } }
    Behavior on accent2 { ColorAnimation { duration: 600 } }

    // own color for the current theme (Settings › Themes), empty = from the picture
    readonly property string accentOverride: {
        try { return JSON.parse(Config.opt.themeAccents)[CurrentTheme.name] || "" } catch (e) { return "" }
    }
    onAccentOverrideChanged: if (Config.ownColorsOn && CurrentTheme.dir !== "") matugen.running = true

    // login screen shows the current theme: copy picture + color to /var/lib/canos (readable by the greeter)
    Timer {
        id: loginCopy
        interval: 2000
        onTriggered: loginWriter.running = true
    }
    Process {
        id: loginWriter
        command: ["sh", "-c", "[ -w /var/lib/canos ] && [ -f \"$1/lock.png\" ] || exit 0; umask 002; cp \"$1/lock.png\" /var/lib/canos/login.png.tmp && mv -f /var/lib/canos/login.png.tmp /var/lib/canos/login.png; printf '%s' \"$2\" > /var/lib/canos/login-accent", "sh", CurrentTheme.dir, String(root.wallAccent)]
    }
    onAccentChanged: loginCopy.restart()

    function alpha(c, a) {
        return Qt.rgba(c.r, c.g, c.b, a)
    }

    function dur(ms) {
        return Math.round(ms * speed)
    }

    function usePalette() {
        if (!palette) return
        const m = light ? "light" : "dark"
        const g = k => palette[k][m].color
        applyColors({
            base: g(light ? "surface" : "surface_container_lowest"),
            surface: g("surface_container"),
            surfaceHigh: g(light ? "surface_container_highest" : "surface_container_high"),
            text: g("on_surface"),
            subtext: g("on_surface_variant"),
            accent: g("primary"),
            accent2: g("secondary")
        })
        wallAccent = palette.primary.dark.color
        onWall = palette.on_surface.dark.color
        night = palette.surface_container_lowest.dark.color
        loginCopy.restart()
    }

    // apps follow (GTK, Firefox, Qt through the portal)
    Timer {
        interval: 2500
        running: true
        onTriggered: root.syncApps()
    }
    Connections {
        target: root
        function onLightChanged() { root.syncApps() }
    }
    function syncApps() {
        if (Edition.priv) return
        Quickshell.execDetached(["sh", "-c", "gsettings set org.gnome.desktop.interface color-scheme \"prefer-$1\"; case \"$(gsettings get org.gnome.desktop.interface gtk-theme)\" in *Adwaita*) [ \"$1\" = dark ] && t=Adwaita-dark || t=Adwaita; gsettings set org.gnome.desktop.interface gtk-theme \"$t\";; esac", "sh", light ? "light" : "dark"])
    }

    function applyColors(c) {
        base = c.base
        surface = c.surface
        surfaceHigh = c.surfaceHigh
        text = c.text
        subtext = c.subtext
        accent = c.accent
        accent2 = c.accent2
    }

    Process {
        id: matugen
        command: ["sh", "-c", "d=\"$1\"; if [ -n \"$2\" ]; then matugen color hex \"$2\" -m dark -t scheme-tonal-spot --json hex --dry-run 2>/dev/null; exit; fi; if [ -f \"$d/matugen.png\" ]; then i=\"$d/matugen.png\"; t=scheme-fidelity; else i=\"$d/lock.png\"; t=scheme-tonal-spot; fi; matugen image \"$i\" -m dark -t $t --json hex --dry-run --prefer saturation 2>/dev/null", "sh", CurrentTheme.dir, root.accentOverride]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.palette = JSON.parse(text).colors
                    root.usePalette()
                } catch (e) {}
            }
        }
    }

    Connections {
        target: CurrentTheme
        function onDirChanged() {
            if (Config.ownColorsOn && CurrentTheme.dir !== "") matugen.running = true
        }
    }

    Connections {
        target: Config
        function onOwnColorsOnChanged() {
            if (Config.ownColorsOn && CurrentTheme.dir !== "") matugen.running = true
        }
    }

    FileView {
        path: Config.ownColorsOn ? "" : Quickshell.env("HOME") + "/.local/state/serpantinum/qs_colors.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try {
                const c = JSON.parse(text())
                root.base = c.base
                root.surface = c.surface0
                root.surfaceHigh = c.surface1
                root.text = c.text
                root.subtext = c.subtext0
                root.accent = c.blue
                root.accent2 = c.sapphire
            } catch (e) {}
        }
    }
}
