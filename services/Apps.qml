pragma Singleton
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import QtQuick
import "../core"

// apps of the dock: pinned ones first, then what is open
Singleton {
    id: root
    readonly property var defaults: ["firefox", "org.gnome.Nautilus", "kitty", "org.gnome.TextEditor", "canvas-store", "canvas-settings"]
    readonly property var pins: {
        const n = DesktopEntries.applications.values.length   // again when the app list is ready
        let p = null
        try { p = JSON.parse(Config.opt.dockPins) } catch (e) {}
        return (p || defaults).filter(id => n > 0 && DesktopEntries.byId(id))
    }
    readonly property var items: {
        const open = {}, order = []
        for (const w of ToplevelManager.toplevels.values) {
            const e = DesktopEntries.heuristicLookup(w.appId)
            const id = e ? e.id : w.appId
            if (!id || w.appId === "org.quickshell") continue
            if (!open[id]) { open[id] = []; order.push(id) }
            open[id].push(w)
        }
        const out = pins.map(id => ({ id: id, pinned: true, windows: open[id] || [] }))
        if (Config.opt.dockRunning) for (const id of order) if (pins.indexOf(id) === -1) out.push({ id: id, pinned: false, windows: open[id] })
        return out
    }

    function save(list) { Config.opt.dockPins = JSON.stringify(list) }
    function pin(id) { if (pins.indexOf(id) === -1) save(pins.concat([id])) }
    function unpin(id) { save(pins.filter(p => p !== id)) }
    function move(id, to) {
        const l = pins.filter(p => p !== id)
        l.splice(Math.max(0, Math.min(l.length, to)), 0, id)
        if (l.join() !== pins.join()) save(l)
    }

    function launch(id) {
        const e = DesktopEntries.byId(id)
        if (e) e.execute()
    }

    function click(item) {
        const w = item.windows
        if (w.length === 0) { launch(item.id); return }
        const i = w.findIndex(x => x.activated)
        w[(i + 1) % w.length].activate()
    }
}
