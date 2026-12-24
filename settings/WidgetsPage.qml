import QtQuick
import Quickshell.Io
import Quickshell.Widgets
import "../core"
import "../services"
import "../ui"

Column {
    id: root
    width: parent ? parent.width : 400
    property var pictures: []
    Process {
        id: finder
        command: ["sh", "-c", "find \"$(xdg-user-dir PICTURES 2>/dev/null || echo \"$HOME/Pictures\")\" \"$(xdg-user-dir DOWNLOAD 2>/dev/null || echo \"$HOME/Downloads\")\" -maxdepth 3 -type f \\( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' \\) -not -path '*/.*' -not -path '*/Screenshots/*' -printf '%T@ %p\\n' 2>/dev/null | sort -rn | head -28 | cut -d' ' -f2-"]
        stdout: StdioCollector { onStreamFinished: root.pictures = text.split("\n").filter(l => l !== "") }
    }

    SettingRow {
        title: Lang.t.widgetsOn
        sub: Lang.t.widgetsOnSub
        Toggle { checked: Config.opt.widgets; onToggled: v => Config.opt.widgets = v }
    }

    Column {
        width: parent.width
        opacity: Config.opt.widgets ? 1 : 0.4
        enabled: Config.opt.widgets

        SettingRow {
            title: Lang.t.widgetsMove
            sub: Lang.t.widgetsMoveSub
            PillButton {
                text: Lang.t.widgetsReset
                onClicked: {
                    let all = {}
                    try { all = JSON.parse(Config.opt.widgetPos) } catch (e) {}
                    delete all[CurrentTheme.name]
                    Config.opt.widgetPos = JSON.stringify(all)
                }
            }
        }
        SettingRow {
            title: Lang.t.widgetSide
            Segmented {
                options: [Lang.t.sideLeft, Lang.t.sideRight]
                values: ["left", "right"]
                value: Config.opt.widgetSide
                onPicked: v => {
                    // new side = widgets line up in the column again (moved ones of this theme too)
                    let all = {}
                    try { all = JSON.parse(Config.opt.widgetPos) } catch (e) {}
                    delete all[CurrentTheme.name]
                    delete all["*"]
                    Config.opt.widgetPos = JSON.stringify(all)
                    Config.opt.widgetSide = v
                }
            }
        }
        SettingRow {
            title: Lang.t.widgetSizes
            sub: Lang.t.widgetSizesSub
            Segmented {
                options: ["S", "M", "L"]
                values: [0.8, 1, 1.25]
                value: { try { const o = JSON.parse(Config.opt.widgetSizes); const v = Object.keys(o).map(k => o[k]); return v.length === 10 && v.every(x => x === v[0]) ? v[0] : 1 } catch (e) { return 1 } }
                onPicked: v => {
                    const o = {}
                    for (const k of ["clock", "weather", "system", "calendar", "music", "count", "battery", "todo", "notes", "photo"]) o[k] = v
                    Config.opt.widgetSizes = JSON.stringify(o)
                }
            }
        }
        SettingRow {
            title: Lang.t.wClock
            Toggle { checked: Config.opt.wClock; onToggled: v => Config.opt.wClock = v }
        }
        SettingRow {
            title: Lang.t.wWeather
            sub: Lang.t.wWeatherSub
            Toggle { checked: Config.opt.wWeather; onToggled: v => Config.opt.wWeather = v }
        }
        SettingRow {
            title: Lang.t.weatherCity
            sub: Lang.t.weatherCitySub
            opacity: Config.opt.wWeather ? 1 : 0.4
            Field {
                width: 200
                text: Config.opt.weatherCity
                placeholder: Lang.t.weatherAuto
                onAccepted: Config.opt.weatherCity = text.trim()
            }
        }
        SettingRow {
            title: Lang.t.weatherLocate
            sub: Lang.t.weatherLocateSub
            opacity: Config.opt.weatherCity === "" ? 1 : 0.4
            Toggle { checked: Weather.locate; onToggled: v => Config.opt.weatherLocate = v ? "auto" : "off" }
        }
        SettingRow {
            title: Lang.t.wSystem
            sub: Lang.t.wSystemSub
            Toggle { checked: Config.opt.wSystem; onToggled: v => Config.opt.wSystem = v }
        }
        SettingRow {
            title: Lang.t.wCalendar
            Toggle { checked: Config.opt.wCalendar; onToggled: v => Config.opt.wCalendar = v }
        }
        SettingRow {
            title: Lang.t.wNotes
            sub: Lang.t.wNotesSub
            Toggle { checked: Config.opt.wNotes; onToggled: v => Config.opt.wNotes = v }
        }
        SettingRow {
            title: Lang.t.wTodo
            sub: Lang.t.wTodoSub
            Toggle { checked: Config.opt.wTodo; onToggled: v => Config.opt.wTodo = v }
        }
        SettingRow {
            title: Lang.t.wBattery
            sub: Lang.t.wBatterySub
            Toggle { checked: Config.opt.wBattery; onToggled: v => Config.opt.wBattery = v }
        }
        SettingRow {
            title: Lang.t.wCount
            sub: Lang.t.wCountSub
            Toggle { checked: Config.opt.wCountdown; onToggled: v => Config.opt.wCountdown = v }
        }
        Row {
            visible: Config.opt.wCountdown
            width: parent.width
            topPadding: 10
            bottomPadding: 10
            spacing: 10
            Field { width: parent.width - 190; placeholder: Lang.t.wCountName; text: Config.opt.countName; onAccepted: Config.opt.countName = text.trim(); input.onActiveFocusChanged: if (!input.activeFocus) Config.opt.countName = text.trim() }
            Field {
                id: when
                width: 180
                placeholder: Lang.t.wCountFormat
                function put() {
                    // 24.12.2026 or 2026-12-24
                    let m = text.trim().match(/^(\d{1,2})\.\s*(\d{1,2})\.\s*(\d{4})$/)
                    let v = m ? [m[3], m[2], m[1]] : null
                    if (!v) { m = text.trim().match(/^(\d{4})-(\d{1,2})-(\d{1,2})$/); v = m ? [m[1], m[2], m[3]] : null }
                    const d = v ? new Date(+v[0], +v[1] - 1, +v[2]) : null
                    bad = text.trim() !== "" && (!d || d.getMonth() !== +v[1] - 1)
                    if (!bad) Config.opt.countDate = v ? v[0] + "-" + v[1].padStart(2, "0") + "-" + v[2].padStart(2, "0") : ""
                }
                property bool bad: false
                border.color: bad ? Theme.bad : input.activeFocus ? Theme.accent : "transparent"
                text: Config.opt.countDate === "" ? "" : Lang.code === "de" ? Config.opt.countDate.split("-").reverse().join(".") : Config.opt.countDate
                onAccepted: put()
                input.onActiveFocusChanged: if (!input.activeFocus) put()
            }
        }
        SettingRow {
            title: Lang.t.wPhoto
            sub: Lang.t.wPhotoSub
            Toggle { checked: Config.opt.wPhoto; onToggled: v => Config.opt.wPhoto = v }
        }
        Flow {
            visible: Config.opt.wPhoto
            width: parent.width
            topPadding: 10
            bottomPadding: 10
            spacing: 8
            onVisibleChanged: if (visible) finder.running = true
            Component.onCompleted: if (visible) finder.running = true
            Repeater {
                model: root.pictures
                ClippingRectangle {
                    required property string modelData
                    width: 84
                    height: 62
                    radius: 12
                    color: Theme.surface
                    border.width: Config.opt.photoPath === modelData ? 3 : 0
                    border.color: Theme.accent
                    contentUnderBorder: true
                    Image { anchors.fill: parent; source: "file://" + modelData; sourceSize.width: 168; fillMode: Image.PreserveAspectCrop; asynchronous: true }
                    TapHandler { onTapped: Config.opt.photoPath = modelData }
                }
            }
            Txt { visible: root.pictures.length === 0; text: Lang.t.wPhotoNone; size: 12; color: Theme.subtext }
        }
        SettingRow {
            title: Lang.t.wMusic
            sub: Lang.t.wMusicSub
            Toggle { checked: Config.opt.wMusic; onToggled: v => Config.opt.wMusic = v }
        }
        Column {
            width: parent.width
            opacity: Config.opt.wMusic ? 1 : 0.4
            enabled: Config.opt.wMusic
            SettingRow {
                title: Lang.t.musicStyle
                Segmented {
                    options: [Lang.t.styleVinyl, Lang.t.styleCover]
                    values: ["vinyl", "cover"]
                    value: Config.opt.musicStyle
                    onPicked: v => Config.opt.musicStyle = v
                }
            }
            SettingRow {
                title: Lang.t.wVisualizer
                Toggle { checked: Config.opt.wVisualizer; onToggled: v => Config.opt.wVisualizer = v }
            }
            SettingRow {
                title: Lang.t.wLyrics
                sub: Lang.t.wLyricsSub
                Toggle { checked: Config.opt.wLyrics; onToggled: v => Config.opt.wLyrics = v }
            }
        }
    }
}
