pragma Singleton
import Quickshell
import Quickshell.Services.UPower
import QtQuick
import "../core"

// tiles of the Control Center; close = the panel closes after a click
Singleton {
    id: root
    readonly property var defaults: ["wifi", "bt", "keyboard", "night", "energy", "mic"]
    readonly property var all: [
        { id: "wifi", icon: Net.icon, title: Lang.t.wifi, sub: Net.label, active: Net.connected, run: () => IslandState.overlay = "wifi" },
        { id: "bt", icon: Bt.icon, title: "Bluetooth", sub: Bt.label, active: Bt.powered, run: () => IslandState.overlay = "bt" },
        { id: "keyboard", icon: "󰌌", title: Lang.t.keyboard, sub: Hypr.layout, active: true, run: () => Hypr.nextLayout() },
        { id: "night", icon: Night.active ? "󰖔" : "󰖙", title: Lang.t.nightLight, sub: Night.label, active: Night.mode !== "off", run: () => Night.cycle() },
        { id: "energy", icon: Power.profileIcon, title: Lang.t.energy, sub: Power.profile === PowerProfile.PowerSaver ? Lang.t.profSaver : Power.profile === PowerProfile.Performance ? Lang.t.profPerf : Lang.t.profBalanced, active: Power.profile !== PowerProfile.Balanced, run: () => Power.cycleProfile() },
        { id: "mic", icon: Audio.micIcon, title: Lang.t.audioInput, sub: Audio.source === null ? "–" : Audio.micMuted ? Lang.t.off : Lang.t.on, active: Audio.source !== null && !Audio.micMuted, run: () => Audio.toggleMic() },
        { id: "light", icon: Theme.light ? "󰖙" : "󰖔", title: Lang.t.tileMode, sub: Theme.light ? Lang.t.modeLight : Lang.t.modeDark, active: Theme.light, run: () => Config.opt.colorMode = Theme.light ? "dark" : "light" },
        { id: "screenshot", icon: "󰹑", title: "Screenshot", sub: Lang.t.tileArea, active: false, run: () => IslandState.startShot() },
        { id: "record", icon: Recorder.active ? "󰓛" : "󰻃", title: Lang.t.shotModeRecord, sub: Recorder.active ? Recorder.time : Lang.t.off, active: Recorder.active, close: true, run: () => Recorder.toggle(false) },
        { id: "color", icon: "󰈊", title: Lang.t.shotModeColor, sub: Shots.color || Lang.t.tilePick, active: false, run: () => IslandState.startPick() },
        { id: "text", icon: "󰊄", title: Lang.t.shotText, sub: Lang.t.tileCopy, active: false, run: () => IslandState.startText() },
        { id: "dnd", icon: Config.opt.dnd ? "󰂛" : "󰂚", title: Lang.t.quiet, sub: Config.opt.dnd ? Lang.t.on : Lang.t.off, active: Config.opt.dnd, run: () => Config.opt.dnd = !Config.opt.dnd },
        { id: "gaming", icon: "󰊴", title: "Gaming", sub: Gaming.active ? Lang.t.on : Lang.t.off, active: Gaming.active, run: () => Gaming.toggle() },
        { id: "dock", icon: "󰇄", title: "Dock", sub: Config.opt.dock ? Lang.t.on : Lang.t.off, active: Config.opt.dock, run: () => Config.opt.dock = !Config.opt.dock },
        { id: "widgets", icon: "󰖲", title: "Widgets", sub: Config.opt.widgets ? Lang.t.on : Lang.t.off, active: Config.opt.widgets, run: () => Config.opt.widgets = !Config.opt.widgets },
        { id: "clipboard", icon: "󰅌", title: Lang.t.tileClip, sub: Lang.t.tileOpen, active: false, run: () => IslandState.openClipboard() },
        { id: "overview", icon: "󰕮", title: Lang.t.overview, sub: Lang.t.tileOpen, active: false, close: true, run: () => IslandState.overview = true },
        { id: "lock", icon: "󰌾", title: Lang.t.powerLock, sub: "Super + L", active: false, close: true, run: () => IslandState.lock() }
    ]
    readonly property var shown: {
        let l = null
        try { l = JSON.parse(Config.opt.ccTiles) } catch (e) {}
        if (!l || l.length === 0) l = defaults
        return l.filter(id => all.some(t => t.id === id))
    }
    function save(l) { Config.opt.ccTiles = JSON.stringify(l) }
    function add(id) { if (shown.indexOf(id) === -1 && shown.length < 12) save(shown.concat([id])) }
    function remove(id) { if (shown.length > 1) save(shown.filter(x => x !== id)) }
    function move(id, to) {
        const l = shown.filter(x => x !== id)
        l.splice(Math.max(0, Math.min(l.length, to)), 0, id)
        if (l.join() !== shown.join()) save(l)
    }
}
