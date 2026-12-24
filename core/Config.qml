pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
import "../services"

Singleton {
    id: root
    readonly property string path: Quickshell.env("HOME") + "/.config/canvas/settings.json"
    property alias opt: adapter
    readonly property bool wallpaperOn: !Edition.priv || adapter.wallpaper
    readonly property bool notificationsOn: !Edition.priv || adapter.notifications
    readonly property bool lockOn: !Edition.priv || adapter.lockscreen
    readonly property bool ownColorsOn: !Edition.priv || adapter.ownColors
    readonly property bool clipboardOn: !Edition.priv && adapter.clipboard
    readonly property string timeFmt: adapter.clock24 ? "HH:mm" : "h:mm AP"

    function systemLang() {
        let l = Quickshell.env("LC_ALL") || Quickshell.env("LC_MESSAGES") || Quickshell.env("LANG") || ""
        if (!l) {
            const m = (localeConf.text() || "").match(/^LANG="?([^"\s]+)/m)
            if (m) l = m[1]
        }
        return l.startsWith("de") ? "de" : "en"
    }

    FileView {
        id: localeConf
        path: "/etc/locale.conf"
        blockLoading: true
    }

    // One write for all changes of a moment. Writing after every single change made the file view
    // read its own older version back in between, and settings changed together got lost.
    Timer {
        id: saveSoon
        interval: 60
        onTriggered: file.writeAdapter()
    }
    Component.onDestruction: if (saveSoon.running) file.writeAdapter()

    FileView {
        id: file
        path: root.path
        blockLoading: true
        watchChanges: true
        onFileChanged: if (!saveSoon.running) reload()
        onAdapterUpdated: saveSoon.start()
        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound) {
                adapter.language = root.systemLang()
                writeAdapter()
            }
        }

        JsonAdapter {
            id: adapter
            property string language: "en"
            property int idleLock: 10
            property bool clipboard: true
            property bool welcomeDone: false
            property bool glass: false
            property real glassOpacity: 0.55
            property string animations: "normal"
            property bool hoverDate: true
            property int musicLinger: 8
            property int notifDuration: 5
            property bool visualizer: true
            property bool systemRings: true
            property bool dnd: false
            property bool wallpaper: false
            property bool notifications: false
            property bool lockscreen: false
            property bool ownColors: false
            property string nightMode: "off"
            property string nightFrom: "20:00"
            property string nightTo: "07:00"
            property int nightTemp: 4500
            property bool batteryWarn: true
            property bool lockOnSleep: true
            property bool clock24: true
            property bool tapToClick: true
            property bool naturalScroll: true
            property bool typingBlock: true
            property real touchpadSpeed: 0
            property real mouseSpeed: 0
            property string kbLayouts: ""
            property string mainDisplay: ""
            property string displays: ""
            property bool displaySetup: false
            property bool termCopyPaste: false
            property bool sounds: true
            property real soundVolume: 0.35
            property bool widgets: true
            property string widgetSide: "right"
            property bool wClock: true
            property bool wWeather: true
            property string weatherCity: ""
            property bool wSystem: false
            property bool wCalendar: false
            property bool wMusic: true
            property string musicStyle: "vinyl"
            property bool wVisualizer: true
            property bool wLyrics: true
            property bool recordAudio: true
            property bool gameAuto: true
            property bool gameDnd: true
            property bool gameHideIsland: false
            property bool gamePerformance: true
            property bool gameNoAnim: true
            property bool gameMuteSounds: true
            property bool phone: false
            property string hiddenThemes: ""
            property string themeAccents: "{}"
            property string widgetPos: "{}"
            property bool lockMusic: true
            property bool lockNotifs: true
            property bool lockWeather: true
            property string dndSchedule: "off"
            property bool themeCursor: true
            property int screenOff: 10
            property int sleepBattery: 30
            property int sleepAc: 0
            property bool lidSleep: true
            property bool borderSpin: false
            property bool updateCheck: true
            property string shortcuts: "{}"
            property string customShortcuts: "[]"
            property string colorMode: "dark"      // "light" | "dark" | "auto" (light from 7 to 19)
            property string winStyle: "{}"         // own window look, only what differs from settings.lua
            property string animStyle: "bouncy"
            property real animSpeed: 1
            property bool themeCircle: true
            property string islandStyle: "pill"    // pill | notch | bar
            property real islandScale: 1
            property string lockClock: "classic"   // classic | big | stacked | analog
            property string lockClockPos: "center"
            property real lockClockSize: 1
            property bool dock: false
            property string dockPos: "bottom"      // bottom | left | right
            property int dockSize: 48
            property string dockHide: "never"      // never | windows | always
            property string dockLook: "float"      // float | edge
            property bool dockZoom: true
            property bool dockRunning: true
            property bool dockApps: true           // button for the launcher
            property bool dockAll: false           // on every display
            property string dockPins: ""     // "" = the usual apps
            property bool shotPreview: true
            property string pickerFormat: "hex"    // hex | rgb | hsl
            property string ccTiles: "[]"
            property string notifApps: "{}"        // { app: "quiet" | "off" }
            property string notifSeen: "[]"
            property string notifPos: "island"     // island | left | right
            property string notifLater: "[]"
            property bool wNotes: false
            property bool wTodo: false
            property bool wPhoto: false
            property bool wBattery: false
            property bool wCountdown: false
            property string widgetSizes: "{}"      // { key: 0.8 | 1 | 1.25 }
            property string noteText: ""
            property string todos: "[]"
            property string photoPath: ""
            property string countName: ""
            property string countDate: ""
            property string seenVersion: ""
            property string weatherLocate: ""   // "auto" | "off" | "" = not asked yet
        }
    }
}
