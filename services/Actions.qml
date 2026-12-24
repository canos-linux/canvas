pragma Singleton
import Quickshell
import QtQuick
import "../core"

// Things the launcher finds besides apps: Canvas actions and settings
Singleton {
    id: root

    // words: extra search words, English and German together. confirm = Enter twice
    readonly property var actions: [
        { id: "lock", name: Lang.t.powerLock, glyph: "󰌾", words: "lock screen sperren", run: () => IslandState.lock() },
        { id: "suspend", name: Lang.t.powerSuspend, glyph: "󰒲", words: "sleep suspend standby schlafen", confirm: true, run: () => Quickshell.execDetached(["systemctl", "suspend"]) },
        { id: "off", name: Lang.t.powerOffLong, glyph: "󰐥", words: "shutdown shut down power off ausschalten herunterfahren", confirm: true, run: () => IslandState.power("off") },
        { id: "reboot", name: Lang.t.powerReboot, glyph: "󰜉", words: "restart reboot neustart neu starten", confirm: true, run: () => IslandState.power("reboot") },
        { id: "logout", name: Lang.t.powerLogout, glyph: "󰍃", words: "log out sign out logout abmelden", confirm: true, run: () => IslandState.power("logout") },
        { id: "screenshot", name: Lang.t.sc_screenshot, glyph: "󰹑", words: "screenshot capture bildschirmfoto", run: () => IslandState.startShot() },
        { id: "text", name: Lang.t.sc_text, glyph: "󰊄", words: "ocr text from image copy text aus bild kopieren", run: () => IslandState.startText() },
        { id: "color", name: Lang.t.sc_color, glyph: "󰈊", words: "color picker pick farbpipette farbe", run: () => IslandState.startPick() },
        { id: "light", name: Lang.t.sc_light, state: Theme.light, glyph: "󰖙", words: "light mode dark theme hell dunkel modus", run: () => Config.opt.colorMode = Theme.light ? "dark" : "light" },
        { id: "dock", name: Lang.t.sc_dock, state: Config.opt.dock, glyph: "󰇄", words: "dock taskbar leiste", run: () => Config.opt.dock = !Config.opt.dock },
        { id: "news", name: Lang.t.newsTitle, glyph: "󰋼", words: "what's new news neu neuigkeiten changelog", run: () => IslandState.newsOpen = true },
        { id: "record", name: Recorder.active ? Lang.t.actRecordStop : Lang.t.sc_record, glyph: "󰻃", words: "record screen video stop bildschirm aufnehmen aufnahme", run: () => Recorder.toggle(false) },
        { id: "recordregion", name: Lang.t.sc_recordregion, glyph: "󰩭", words: "record area region video bereich aufnehmen aufnahme", run: () => IslandState.startRecordRegion() },
        { id: "dnd", name: Lang.t.dnd, state: Config.opt.dnd, glyph: "󰂛", words: "do not disturb quiet silent dnd nicht stören ruhe", run: () => Config.opt.dnd = !Config.opt.dnd },
        { id: "night", name: Lang.t.nightLight, state: Night.mode !== "off", glyph: "󰖔", words: "night light blue filter nachtlicht blaulicht", run: () => Night.cycle() },
        { id: "gaming", name: Lang.t.sc_gaming, state: Gaming.active, glyph: "󰊴", words: "gaming mode game performance spielen", run: () => Gaming.toggle() },
        { id: "clipboard", name: Lang.t.sc_clipboard, glyph: "󰅌", words: "clipboard copy history zwischenablage kopieren", run: () => IslandState.openClipboard() },
        { id: "emoji", name: Lang.t.sc_emoji, glyph: "󰞅", words: "emoji smiley", run: () => IslandState.openEmoji() },
        { id: "wifi", name: "Wi-Fi", glyph: "󰖩", words: "wifi wlan network internet netzwerk", run: () => IslandState.overlay = "wifi" },
        { id: "bt", name: "Bluetooth", glyph: "󰂯", words: "bluetooth headphones kopfhörer", run: () => IslandState.overlay = "bt" },
        { id: "audio", name: Lang.t.actAudio, glyph: "󰕾", words: "sound audio volume speaker output ton lautstärke lautsprecher", run: () => IslandState.overlay = "audio" },
        { id: "overview", name: Lang.t.sc_overview, glyph: "󰕮", words: "overview windows workspaces übersicht fenster", run: () => IslandState.overview = true },
        { id: "shortcuts", name: Lang.t.sc_shortcuts, glyph: "󰌌", words: "keyboard shortcuts keys tastenkürzel tastenkombination hilfe help", run: () => IslandState.overlay = "keys" },
        { id: "update", name: Lang.t.updatesRun, glyph: "󰚰", words: "update upgrade system aktualisieren", run: () => Updates.run() }
    ].filter(a => a.id !== "update" || !Edition.priv)

    readonly property var pages: [
        { page: "look", name: Lang.t.pageLook, glyph: "󰏘", items: ["language", "glass", "glassOpacity", "colorMode", "themeCircle", "themeCursor", "sounds", "soundVolume"], words: "light dark hell dunkel appearance language sprache aussehen" },
        { page: "themes", name: Lang.t.pageThemes, glyph: "󰸉", items: ["themeColor"], words: "themes wallpaper colors hintergrund farben design", community: true },
        { page: "island", name: Lang.t.pageIsland, glyph: "󱂬", items: ["islandStyle", "hoverDate", "musicLinger", "shotPreview", "pickerFormat", "recordAudio"], words: "island insel notch bar pill leiste screenshot" },
        { page: "windows", name: Lang.t.pageWindows, glyph: "󰖯", items: ["winRound", "winGaps", "winBorder", "winShadow", "winBlur", "winActive", "winInactive", "animSpeed", "animOffTitle", "borderSpin"], words: "windows corners gaps blur animations style fenster ecken abstände animationen stil" },
        { page: "dock", name: Lang.t.pageDock, glyph: "󰇄", items: ["dockOn", "dockPos", "dockLook", "dockHide", "dockZoom", "dockRunning", "dockAppsButton", "dockAll"], words: "dock taskbar pinned leiste angeheftet", community: true },
        { page: "lock", name: Lang.t.pageLock, glyph: "󰌾", items: ["lockClockPos", "lockMusic", "lockNotifs", "lockWeather"], words: "lock screen clock sperrbildschirm uhr" },
        { page: "notifications", name: Lang.t.notifications, glyph: "󰂚", items: ["notifPos", "notifTime", "dnd", "dndSchedule", "notifPerApp"], words: "notifications mute do not disturb benachrichtigungen stumm" },
        { page: "center", name: Lang.t.pageCenter, glyph: "󰕮", items: ["visualizer", "rings"], words: "control center tiles kacheln" },
        { page: "widgets", name: Lang.t.pageWidgets, glyph: "󰖲", items: ["widgetsOn", "widgetSide", "widgetSizes", "wNotes", "wTodo", "wBattery", "wCount", "wPhoto", "wClock", "wWeather", "weatherCity", "weatherLocate", "wSystem", "wCalendar", "wMusic", "musicStyle", "wLyrics", "wVisualizer"], words: "widgets desktop weather wetter" },
        { page: "gaming", name: Lang.t.pageGaming, glyph: "󰊴", items: ["gameAuto", "gameDnd", "gameHideIsland", "gamePerformance", "gameNoAnim", "gameMuteSounds"], words: "gaming spiele" },
        { page: "phone", name: Lang.t.pagePhone, glyph: "󰄜", items: ["phoneOn"], words: "phone kde connect handy telefon" },
        { page: "recovery", name: Lang.t.pageRecovery, glyph: "󰁯", items: [], words: "recovery snapshot restore backup wiederherstellung zurücksetzen", community: true },
        { page: "display", name: Lang.t.pageDisplay, glyph: "󰍹", items: ["resolution", "refreshRate", "scale", "displayMain", "displayMirror", "displayVrr"], words: "display monitor screen bildschirm" },
        { page: "power", name: Lang.t.pagePower, glyph: "󰁹", items: ["screenOff", "idleLock", "sleepBattery", "sleepAc", "lidSleep", "lockOnSleep", "batteryWarn"], words: "power battery energy sleep lid akku strom energie schlaf deckel" },
        { page: "input", name: Lang.t.pageInput, glyph: "󰌌", items: ["kbLayouts", "mouseSpeed", "touchpadSpeed", "naturalScroll", "tapToClick", "typingBlock", "termCopyPaste"], words: "keyboard mouse touchpad layout tastatur maus" },
        { page: "shortcuts", name: Lang.t.pageShortcuts, glyph: "󰌌", items: [], words: "shortcuts keybinds hotkeys tastenkürzel" },
        { page: "system", name: Lang.t.pageSystem, glyph: "󰒔", items: ["nightLight", "nightStrength", "clipboard", "welcomeAgain"], words: "system" },
        { page: "apps", name: Lang.t.pageApps, glyph: "󰀻", items: [], words: "default apps autostart standard" },
        { page: "account", name: Lang.t.pageAccount, glyph: "󰀄", items: ["accountName"], words: "account user password picture konto benutzer passwort bild" },
        { page: "time", name: Lang.t.pageTime, glyph: "󰥔", items: ["autoTime", "clock24", "timezone"], words: "time date clock timezone uhrzeit datum zeitzone" },
        { page: "about", name: Lang.t.pageAbout, glyph: "󰋼", items: ["updateCheck"], words: "about version update info über" }
    ].filter(p => !p.community || !Edition.priv)

    // row = title of the setting to jump to
    function openSettings(page, row) {
        IslandState.settingsFocus = ""
        IslandState.settingsPage = ""
        IslandState.settingsPage = page
        IslandState.settingsOpen = true
        IslandState.settingsFocus = row || ""
    }

    function rank(name, words, q) {
        const n = name.toLowerCase()
        if (n.startsWith(q)) return 4
        if (n.split(/[\s\-_.]+/).some(w => w.startsWith(q))) return 3
        if (words.split(" ").some(w => w.startsWith(q)) || q.length > 3 && words.indexOf(q) !== -1) return 2.5
        return q.length > 2 && n.indexOf(q) !== -1 ? 1.5 : 0
    }

    // -> [{ s: score, r: launcher row }]
    function search(q) {
        const out = []
        if (q.length < 2) return out
        for (const a of actions) {
            const s = rank(a.name, a.words, q)
            if (s > 0) out.push({ s: s - 0.2, r: { kind: "action", id: a.id, name: a.name, sub: a.state === undefined ? Lang.t.actAction : a.state ? Lang.t.actOn : Lang.t.actOff, glyph: a.glyph, confirm: a.confirm === true, go: a.run } })
        }
        for (const p of pages) {
            const s = rank(p.name, p.words, q)
            if (s > 0) out.push({ s: s - 0.4, r: { kind: "setting", id: "page:" + p.page, name: p.name, sub: Lang.t.settingsWord, glyph: p.glyph, go: () => openSettings(p.page) } })
            for (const k of p.items) {
                const t = Lang.t[k]
                if (typeof t !== "string") continue
                const si = rank(t, "", q)
                if (si > 0) out.push({ s: si - 0.6, r: { kind: "setting", id: p.page + ":" + k, name: t, sub: Lang.t.settingsWord + " › " + p.name, glyph: p.glyph, go: () => openSettings(p.page, t) } })
            }
        }
        return out
    }
}
