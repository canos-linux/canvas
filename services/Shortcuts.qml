pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
import "../core"

// Keyboard shortcuts: list for Settings and the overview (Super + F1), own keys and own commands.
// "file" = bound in the user's keybinds.lua; everything else is bound in canvas-binds.lua (HyprConf writes lua()).
Singleton {
    id: root
    readonly property var groups: ["canvas", "apps", "windows"]
    readonly property var defs: [
        { id: "launcher", group: "canvas", keys: "SUPER + D", file: true },
        { id: "overview", group: "canvas", keys: "SUPER + TAB" },
        { id: "center", group: "canvas", keys: "SUPER + B", file: true },
        { id: "themes", group: "canvas", keys: "SUPER + T", file: true },
        { id: "settings", group: "canvas", keys: "SUPER + I", file: true },
        { id: "store", group: "canvas", keys: "" },
        { id: "clipboard", group: "canvas", keys: "SUPER + V", file: true },
        { id: "emoji", group: "canvas", keys: "SUPER + PERIOD" },
        { id: "screenshot", group: "canvas", keys: "PRINT", file: true },
        { id: "text", group: "canvas", keys: "SUPER + SHIFT + T" },
        { id: "color", group: "canvas", keys: "SUPER + SHIFT + C" },
        { id: "light", group: "canvas", keys: "" },
        { id: "dock", group: "canvas", keys: "" },
        { id: "recordregion", group: "canvas", keys: "SUPER + SHIFT + R" },
        { id: "record", group: "canvas", keys: "SUPER + ALT + R" },
        { id: "gaming", group: "canvas", keys: "SUPER + G" },
        { id: "lock", group: "canvas", keys: "SUPER + L", file: true, opts: "{ locked = true }" },
        { id: "power", group: "canvas", keys: "SUPER + ESCAPE", file: true },
        { id: "shortcuts", group: "canvas", keys: "SUPER + F1" },
        { id: "terminal", group: "apps", keys: "SUPER + RETURN", file: true, lua: 'hl.dsp.exec_cmd(_G.terminal or "kitty")' },
        { id: "browser", group: "apps", keys: "SUPER + F", file: true, lua: 'hl.dsp.exec_cmd("firefox")' },
        { id: "files", group: "apps", keys: "SUPER + E", file: true, lua: 'hl.dsp.exec_cmd("nautilus")' },
        { id: "close", group: "windows", keys: "SUPER + Q", file: true, lua: "hl.dsp.window.close()" },
        { id: "float", group: "windows", keys: "SUPER + SHIFT + F", file: true, lua: 'hl.dsp.window.float({ action = "toggle" })' },
        { id: "maximize", group: "windows", keys: "SUPER + SHIFT + RETURN", file: true, lua: 'hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" })' }
    ]
    // fixed ones, only shown in the overview
    readonly property var fixed: [
        { id: "focus", keys: "SUPER + ←↑↓→" },
        { id: "move", keys: "SUPER + CTRL + ←↑↓→" },
        { id: "resize", keys: "SUPER + SHIFT + ←↑↓→" },
        { id: "space", keys: "SUPER + 1 … 0" },
        { id: "tospace", keys: "SUPER + SHIFT + 1 … 0" },
        { id: "drag", keys: "SUPER + " + (Lang.code === "de" ? "MAUS LINKS" : "LEFT MOUSE") },
        { id: "mresize", keys: "SUPER + " + (Lang.code === "de" ? "MAUS RECHTS" : "RIGHT MOUSE") }
    ]

    readonly property var changed: { try { return JSON.parse(Config.opt.shortcuts) || {} } catch (e) { return {} } }
    readonly property var custom: { try { return JSON.parse(Config.opt.customShortcuts) || [] } catch (e) { return [] } }
    property var bound: null   // canonical keys Hyprland knows right now

    function name(d) { return Lang.t["sc_" + d.id] || d.id }
    function keysOf(d) {
        if (changed[d.id] !== undefined) return changed[d.id]
        // removed by hand in keybinds.lua: do not show a key that does nothing
        if (d.file && bound && bound.indexOf(canon(d.keys)) === -1) return ""
        return d.keys
    }
    function isChanged(d) { return changed[d.id] !== undefined }

    function canon(keys) {
        const p = keys.toUpperCase().split("+").map(s => s.trim()).filter(s => s !== "")
        const key = p.pop() || ""
        return p.sort().concat([key]).join("+")
    }

    // what already uses these keys ("" = free); own = id or "c<index>" of the entry that is being changed
    function usedBy(keys, own) {
        const c = canon(keys)
        for (const d of defs) if (d.id !== own && keysOf(d) !== "" && canon(keysOf(d)) === c) return name(d)
        for (let i = 0; i < custom.length; i++) if ("c" + i !== own && custom[i].keys && canon(custom[i].keys) === c) return custom[i].name
        const def = defs.find(d => d.id === own)
        const cur = def ? keysOf(def) : own.startsWith("c") && custom[own.slice(1)] ? custom[own.slice(1)].keys : ""
        // keys of an entry that moved away are free, even if Hyprland has not reloaded yet
        const freed = defs.some(d => isChanged(d) && canon(d.keys) === c)
        if (bound && bound.indexOf(c) !== -1 && canon(cur || "") !== c && !freed) return Lang.t.scOther
        return ""
    }

    function setKeys(id, keys) {
        if (id.startsWith("c")&& custom[id.slice(1)]) {
            const l = JSON.parse(JSON.stringify(custom))
            l[id.slice(1)].keys = keys
            Config.opt.customShortcuts = JSON.stringify(l)
            return
        }
        const m = Object.assign({}, changed)
        const d = defs.find(x => x.id === id)
        if (d && canon(d.keys) === canon(keys)) delete m[id]
        else m[id] = keys
        Config.opt.shortcuts = JSON.stringify(m)
    }
    function reset(id) {
        const m = Object.assign({}, changed)
        delete m[id]
        Config.opt.shortcuts = JSON.stringify(m)
    }
    function resetAll() { Config.opt.shortcuts = "{}" }
    function addCustom(name, cmd) {
        Config.opt.customShortcuts = JSON.stringify(custom.concat([{ name: name || cmd, cmd: cmd, keys: "" }]))
    }
    function removeCustom(i) {
        Config.opt.customShortcuts = JSON.stringify(custom.filter((x, k) => k !== i))
    }

    // Qt key event -> "SUPER + SHIFT + X", "" = modifier only, null = not possible
    function fromEvent(e) {
        if ([Qt.Key_Meta, Qt.Key_Super_L, Qt.Key_Super_R, Qt.Key_Control, Qt.Key_Shift, Qt.Key_Alt, Qt.Key_AltGr].indexOf(e.key) !== -1) return ""
        const names = {}
        names[Qt.Key_Return] = "RETURN"; names[Qt.Key_Enter] = "KP_ENTER"; names[Qt.Key_Space] = "SPACE"; names[Qt.Key_Tab] = "TAB"; names[Qt.Key_Backtab] = "TAB"
        names[Qt.Key_Escape] = "ESCAPE"; names[Qt.Key_Print] = "PRINT"; names[Qt.Key_Delete] = "DELETE"; names[Qt.Key_Insert] = "INSERT"; names[Qt.Key_Backspace] = "BACKSPACE"
        names[Qt.Key_Home] = "HOME"; names[Qt.Key_End] = "END"; names[Qt.Key_PageUp] = "PRIOR"; names[Qt.Key_PageDown] = "NEXT"; names[Qt.Key_Pause] = "PAUSE"
        names[Qt.Key_Left] = "LEFT"; names[Qt.Key_Right] = "RIGHT"; names[Qt.Key_Up] = "UP"; names[Qt.Key_Down] = "DOWN"
        names[Qt.Key_Comma] = "COMMA"; names[Qt.Key_Period] = "PERIOD"; names[Qt.Key_Minus] = "MINUS"; names[Qt.Key_Plus] = "PLUS"; names[Qt.Key_Slash] = "SLASH"
        names[Qt.Key_Adiaeresis] = "ADIAERESIS"; names[Qt.Key_Odiaeresis] = "ODIAERESIS"; names[Qt.Key_Udiaeresis] = "UDIAERESIS"
        let k = names[e.key] || ""
        // number row by position: Shift turns 1 into ! (or something else, depending on the layout)
        if (!k && e.nativeScanCode >= 10 && e.nativeScanCode <= 19) k = String((e.nativeScanCode - 9) % 10)
        if (!k && e.key >= Qt.Key_A && e.key <= Qt.Key_Z) k = String.fromCharCode(e.key)
        if (!k && e.key >= Qt.Key_F1 && e.key <= Qt.Key_F24) k = "F" + (e.key - Qt.Key_F1 + 1)
        if (!k) return null
        const mods = []
        if (e.modifiers & Qt.MetaModifier) mods.push("SUPER")
        if (e.modifiers & Qt.ControlModifier) mods.push("CTRL")
        if (e.modifiers & Qt.AltModifier) mods.push("ALT")
        if (e.modifiers & Qt.ShiftModifier) mods.push("SHIFT")
        // a plain letter must stay usable for typing
        if (!(k === "PRINT" || k === "PAUSE" || /^F\d+$/.test(k)) && !mods.some(m => m !== "SHIFT")) return null
        return mods.concat([k]).join(" + ")
    }

    // nice key names for the pills
    function parts(keys) {
        const de = Lang.code === "de"
        const map = { SUPER: "Super", CTRL: de ? "Strg" : "Ctrl", ALT: "Alt", SHIFT: de ? "Umschalt" : "Shift", RETURN: de ? "Enter" : "Enter", KP_ENTER: "Num Enter", ESCAPE: "Esc", PERIOD: ".", COMMA: ",", MINUS: "-", PLUS: "+", SLASH: "/", TAB: "Tab", SPACE: de ? "Leertaste" : "Space", PRINT: de ? "Druck" : "Print", PRIOR: de ? "Bild ↑" : "Page up", NEXT: de ? "Bild ↓" : "Page down", DELETE: de ? "Entf" : "Del", INSERT: de ? "Einfg" : "Insert", HOME: de ? "Pos1" : "Home", END: de ? "Ende" : "End", LEFT: "←", RIGHT: "→", UP: "↑", DOWN: "↓", ADIAERESIS: "Ä", ODIAERESIS: "Ö", UDIAERESIS: "Ü", BACKSPACE: "⌫" }
        return keys.split(" + ").map(k => map[k] || (k.length > 3 ? k.charAt(0) + k.slice(1).toLowerCase() : k))
    }

    function lua() {
        const str = s => JSON.stringify(String(s).replace(/[\x00-\x1f]/g, " "))
        let l = "-- Written by Canvas (Settings › Shortcuts)\n"
        // first free all keys that moved, another entry may use them now
        for (const d of defs) if (d.file && isChanged(d)) l += "hl.unbind(" + str(d.keys) + ")\n"
        for (const d of defs) {
            const k = isChanged(d) ? changed[d.id] : d.file ? "" : d.keys
            if (k) l += "hl.bind(" + str(k) + ", " + (d.lua || 'hl.dsp.exec_cmd("canvas ' + d.id + '")') + (d.opts ? ", " + d.opts : "") + ")\n"
        }
        for (const c of custom) if (c.keys && c.cmd) l += "hl.bind(" + str(c.keys) + ", hl.dsp.exec_cmd(" + str(c.cmd) + "))\n"
        return l
    }

    function refresh() { query.running = true }
    Process {
        id: query
        running: true
        command: ["hyprctl", "binds", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.bound = JSON.parse(text).map(b => {
                        const m = []
                        if (b.modmask & 64) m.push("SUPER")
                        if (b.modmask & 4) m.push("CTRL")
                        if (b.modmask & 8) m.push("ALT")
                        if (b.modmask & 1) m.push("SHIFT")
                        return root.canon(m.concat([b.key]).join("+"))
                    })
                } catch (e) {}
            }
        }
    }
    onChangedChanged: refreshLater.restart()
    onCustomChanged: refreshLater.restart()
    Timer {
        id: refreshLater
        interval: 1200
        onTriggered: root.refresh()
    }
}
