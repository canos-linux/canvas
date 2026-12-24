import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import QtQuick
import "../core"
import "../services"
import "../ui"

PanelWindow {
    id: desk
    readonly property bool onLeft: Config.opt.widgetSide === "left"

    visible: Config.opt.widgets && !Gaming.active
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "canvas-widgets"
    WlrLayershell.keyboardFocus: Config.opt.wNotes || Config.opt.wTodo ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    mask: Region {
        Region { item: clockW }
        Region { item: weatherW }
        Region { item: systemW }
        Region { item: cal }
        Region { item: music }
        Region { item: notesW }
        Region { item: todoW }
        Region { item: photoW }
        Region { item: batteryW }
        Region { item: countW }
        Region { item: menu.visible ? menu : null }
    }

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    // saved positions per theme, as fractions of the screen: { theme: { key: [fx, fy] } }
    readonly property var saved: {
        try { return (JSON.parse(Config.opt.widgetPos)[CurrentTheme.name]) || {} } catch (e) { return {} }
    }
    readonly property var sizes: { try { return JSON.parse(Config.opt.widgetSizes) || {} } catch (e) { return {} } }
    // the column stays clear of a dock on the same side
    readonly property real side: 24 + (Config.opt.dock && Config.opt.dockHide === "never" && Config.opt.dockPos === Config.opt.widgetSide ? Config.opt.dockSize + 30 : 0)
    readonly property real low: Config.opt.dock && Config.opt.dockHide === "never" && Config.opt.dockPos === "bottom" ? Config.opt.dockSize + 50 : 24

    function setSize(key, f) {
        const o = Object.assign({}, sizes)
        o[key] = f
        Config.opt.widgetSizes = JSON.stringify(o)
    }

    function save(key, x, y) {
        let all = {}
        try { all = JSON.parse(Config.opt.widgetPos) } catch (e) {}
        const t = Object.assign({}, all[CurrentTheme.name] || {})
        t[key] = [Math.round(x / width * 1000) / 1000, Math.round(y / height * 1000) / 1000]
        all[CurrentTheme.name] = t
        Config.opt.widgetPos = JSON.stringify(all)
    }

    Binding {
        target: Sys
        property: "widget"
        value: desk.visible && Config.opt.wSystem
    }

    // a widget you can drag anywhere; without a saved position it sits in the column on the side
    component Movable: Item {
        id: mv
        required property string key
        property Item prev: null
        property real h: 100          // height at medium size
        property bool on: true
        property int turn: 0          // order when the desktop appears
        readonly property real f: desk.sizes[key] || 1
        default property alias content: inner.data
        // column on the side; what does not fit any more starts the next column
        readonly property real nextY: prev ? prev.defY + (prev.on ? prev.height + 16 : 0) : 80
        readonly property bool wraps: on && nextY > 80 && nextY + height > desk.height - desk.low
        readonly property int colN: (prev ? prev.colN : 0) + (wraps ? 1 : 0)
        readonly property real defY: wraps ? 80 : nextY
        readonly property real defX: desk.onLeft ? desk.side + colN * 356 : desk.width - width - desk.side - colN * 356
        readonly property var pos: desk.saved[key] || null
        width: 332 * f
        height: h * f
        x: pos ? Math.min(desk.width - width, pos[0] * desk.width) : defX
        y: pos ? Math.min(desk.height - height, pos[1] * desk.height) : defY
        Behavior on x { enabled: !drag.active && IslandState.desktopIn; NumberAnimation { duration: Theme.dur(300); easing.type: Easing.OutCubic } }
        Behavior on y { enabled: !drag.active && IslandState.desktopIn; NumberAnimation { duration: Theme.dur(300); easing.type: Easing.OutCubic } }
        // login and unlock: one after the other
        property real come: 0
        visible: on && come > 0
        opacity: come
        transform: Translate { x: (desk.onLeft ? -50 : 50) * (1 - mv.come) }
        SequentialAnimation {
            id: comeIn
            PauseAnimation { duration: Theme.dur(260 + mv.turn * 80) }
            NumberAnimation { target: mv; property: "come"; to: 1; duration: Theme.dur(480); easing.type: Easing.OutCubic }
        }
        Connections {
            target: IslandState
            function onDesktopInChanged() {
                comeIn.stop()
                if (IslandState.desktopIn) comeIn.start()
                else mv.come = 0
            }
        }
        Component.onCompleted: if (IslandState.desktopIn) come = 1
        Item {
            id: inner
            width: 332
            height: mv.h
            scale: mv.f
            transformOrigin: Item.TopLeft
        }
        TapHandler {
            acceptedButtons: Qt.RightButton
            onTapped: p => desk.openMenu(mv, p.position)
        }
        scale: drag.active ? 1.03 : 1
        Behavior on scale { NumberAnimation { duration: 150 } }
        z: drag.active ? 5 : 1
        DragHandler {
            id: drag
            target: mv
            xAxis.minimum: 0
            xAxis.maximum: desk.width - mv.width
            yAxis.minimum: 0
            yAxis.maximum: desk.height - mv.height
            onActiveChanged: {
                if (!active) {
                    desk.save(mv.key, mv.x, mv.y)
                    mv.x = Qt.binding(() => mv.pos ? Math.min(desk.width - mv.width, mv.pos[0] * desk.width) : mv.defX)
                    mv.y = Qt.binding(() => mv.pos ? Math.min(desk.height - mv.height, mv.pos[1] * desk.height) : mv.defY)
                }
            }
        }
    }

    component Card: Rectangle {
        width: 332
        radius: 28
        color: Theme.alpha(Theme.base, Theme.light ? 0.8 : 0.62)
        border.width: 1
        border.color: Theme.alpha(Theme.accent, 0.18)
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    Item {
        id: col
        anchors.fill: parent

        // clock
        Movable {
            id: clockW
            key: "clock"
            on: Config.opt.wClock
            h: 130
            Column {
                anchors.horizontalCenter: parent.horizontalCenter
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 8
                Txt {
                    // Qt: "h" without AP is still 24 h -> format with AP and show it small
                    text: Config.opt.clock24 ? Qt.formatTime(clock.date, "HH:mm") : Qt.formatTime(clock.date, "h:mm AP").replace(/\s*[AP]M$/i, "")
                    size: 82
                    weight: Font.Bold
                    color: Theme.onWall
                    style: Text.Raised
                    styleColor: Theme.alpha(Theme.night, 0.5)
                }
                Txt {
                    visible: !Config.opt.clock24
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 18
                    text: Qt.formatTime(clock.date, "AP")
                    size: 22
                    weight: Font.Bold
                    color: Theme.wallAccent
                }
                }
                Txt {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: clock.date.toLocaleString(Lang.locale, Lang.t.dateLong)
                    size: 17
                    weight: Font.DemiBold
                    color: Theme.wallAccent
                    style: Text.Raised
                    styleColor: Theme.alpha(Theme.night, 0.5)
                }
            }
        }

        // weather
        Movable {
            id: weatherW
            key: "weather"
            prev: clockW
            on: Config.opt.wWeather && Weather.ok
            turn: 1
            h: 96
        Card {
            anchors.fill: parent
            Icon {
                id: wIcon
                anchors.left: parent.left
                anchors.leftMargin: 22
                anchors.verticalCenter: parent.verticalCenter
                text: Weather.icon
                size: 44
                color: Theme.accent
                hoverable: false
            }
            Column {
                anchors.left: wIcon.right
                anchors.leftMargin: 16
                anchors.verticalCenter: parent.verticalCenter
                Txt { text: Math.round(Weather.temp) + "°"; size: 30; weight: Font.Bold }
                Txt { text: Weather.label; size: 13; color: Theme.subtext }
            }
            Column {
                anchors.right: parent.right
                anchors.rightMargin: 22
                anchors.verticalCenter: parent.verticalCenter
                Txt { anchors.right: parent.right; text: Weather.place; size: 13; weight: Font.DemiBold }
                Txt { anchors.right: parent.right; text: "↑ " + Math.round(Weather.high) + "°   ↓ " + Math.round(Weather.low) + "°"; size: 12; color: Theme.subtext }
            }
        }

        }

        // system
        Movable {
            id: systemW
            key: "system"
            prev: weatherW
            on: Config.opt.wSystem
            turn: 2
            h: 112
        Card {
            anchors.fill: parent
            Row {
                anchors.centerIn: parent
                spacing: 26
                Repeater {
                    model: [
                        { label: "CPU", v: Sys.cpu, t: Math.round(Sys.cpu * 100) + "%" },
                        { label: "RAM", v: Sys.ram, t: Math.round(Sys.ram * 100) + "%" },
                        { label: Lang.t.temp, v: Math.min(1, Sys.temp / 100), t: Sys.temp > 0 ? Math.round(Sys.temp) + "°" : "–" }
                    ]
                    Ring {
                        value: modelData.v
                        label: modelData.label
                        text: modelData.t
                    }
                }
            }
        }

        }

        // calendar
        Movable {
            id: cal
            key: "calendar"
            prev: systemW
            on: Config.opt.wCalendar
            turn: 3
            h: calCol.implicitHeight + 32
            readonly property date first: new Date(clock.date.getFullYear(), clock.date.getMonth(), 1)
            readonly property int offset: (first.getDay() + 6) % 7
            readonly property int days: new Date(clock.date.getFullYear(), clock.date.getMonth() + 1, 0).getDate()
            Card { anchors.fill: parent }
            Column {
                id: calCol
                anchors.centerIn: parent
                spacing: 8
                Txt {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: clock.date.toLocaleString(Lang.locale, "MMMM yyyy")
                    size: 15
                    weight: Font.Bold
                }
                Grid {
                    columns: 7
                    spacing: 4
                    Repeater {
                        model: 7
                        Txt {
                            width: 40
                            horizontalAlignment: Text.AlignHCenter
                            text: Lang.locale.dayName((index + 1) % 7, Locale.NarrowFormat)
                            size: 11
                            color: Theme.subtext
                        }
                    }
                    Repeater {
                        model: cal.offset + cal.days
                        Rectangle {
                            readonly property int day: index - cal.offset + 1
                            readonly property bool today: day === clock.date.getDate()
                            width: 40
                            height: 30
                            radius: 15
                            color: today ? Theme.accent : "transparent"
                            Txt {
                                anchors.centerIn: parent
                                visible: parent.day > 0
                                text: parent.day
                                size: 13
                                weight: parent.today ? Font.Bold : Font.Normal
                                color: parent.today ? Theme.base : Theme.text
                            }
                        }
                    }
                }
            }
        }

        // music
        Movable {
            id: music
            key: "music"
            prev: cal
            on: Config.opt.wMusic && Media.player !== null
            turn: 4
            h: musicCol.implicitHeight + 36
            readonly property bool vinyl: Config.opt.musicStyle === "vinyl"
            Card { anchors.fill: parent }

            Column {
                id: musicCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 18
                spacing: 14

                Row {
                    spacing: 16
                    Item {
                        width: 112
                        height: 112
                        // vinyl record: grooves + cover as label
                        Rectangle {
                            id: disc
                            visible: music.vinyl
                            anchors.fill: parent
                            radius: width / 2
                            color: "#0d0d0f"
                            border.width: 1
                            border.color: Theme.alpha(Theme.text, 0.15)
                            Repeater {
                                model: 5
                                Rectangle {
                                    anchors.centerIn: parent
                                    width: disc.width - 14 - index * 12
                                    height: width
                                    radius: width / 2
                                    color: "transparent"
                                    border.width: 1
                                    border.color: Qt.rgba(1, 1, 1, 0.05 + (index % 2) * 0.03)
                                }
                            }
                            ClippingRectangle {
                                anchors.centerIn: parent
                                width: 46
                                height: 46
                                radius: 23
                                color: Theme.accent
                                Image {
                                    anchors.fill: parent
                                    source: Media.art
                                    fillMode: Image.PreserveAspectCrop
                                    asynchronous: true
                                }
                            }
                            Rectangle {
                                anchors.centerIn: parent
                                width: 6
                                height: 6
                                radius: 3
                                color: "#0d0d0f"
                            }
                            Rectangle {
                                x: parent.width * 0.62
                                y: parent.height * 0.14
                                width: 18
                                height: 4
                                radius: 2
                                rotation: 40
                                color: Qt.rgba(1, 1, 1, 0.12)
                            }
                            RotationAnimation on rotation {
                                running: Media.playing && music.vinyl && music.visible
                                loops: Animation.Infinite
                                from: disc.rotation
                                to: disc.rotation + 360
                                duration: 4000
                            }
                        }
                        ClippingRectangle {
                            visible: !music.vinyl
                            anchors.fill: parent
                            radius: 20
                            color: Theme.surfaceHigh
                            Image {
                                anchors.fill: parent
                                source: Media.art
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                            }
                        }
                    }

                    Column {
                        width: musicCol.width - 128
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 4
                        Txt { width: parent.width; text: Media.title; size: 16; weight: Font.Bold; elide: Text.ElideRight }
                        Txt { width: parent.width; text: Media.artist; size: 13; color: Theme.subtext; elide: Text.ElideRight }
                        Row {
                            topPadding: 10
                            spacing: 20
                            Icon { text: "󰒮"; size: 22; onClicked: Media.previous() }
                            Icon { text: Media.playing ? "󰏤" : "󰐊"; size: 26; color: Theme.accent; onClicked: Media.toggle() }
                            Icon { text: "󰒭"; size: 22; onClicked: Media.next() }
                        }
                    }
                }

                // visualizer: 8 cava levels mirrored to 16 bars
                Row {
                    visible: Config.opt.wVisualizer
                    anchors.horizontalCenter: parent.horizontalCenter
                    height: 40
                    spacing: 5
                    Repeater {
                        model: 16
                        Rectangle {
                            readonly property real lv: Media.levels[index < 8 ? 7 - index : index - 8] || 0
                            anchors.bottom: parent.bottom
                            width: 13
                            height: 4 + lv / 100 * 36
                            radius: 4
                            color: Theme.alpha(Theme.accent, 0.5 + lv / 200)
                            Behavior on height { NumberAnimation { duration: 90 } }
                        }
                    }
                }

                Column {
                    visible: Config.opt.wLyrics && Lyrics.lines.length > 0
                    width: parent.width
                    spacing: 4
                    Txt {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        text: Lyrics.current || "♪"
                        size: 16
                        weight: Font.DemiBold
                        wrapMode: Text.WordWrap
                    }
                    Txt {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        text: Lyrics.next
                        size: 13
                        color: Theme.subtext
                        wrapMode: Text.WordWrap
                    }
                }
            }
        }

        component Plain: Movable {
            id: pw
            property string kind: ""
            h: body.implicitHeight + 36
            Card { anchors.fill: parent }
            Extra { id: body; x: 18; y: 18; width: 296; kind: pw.kind; visible: pw.on; today: clock.date }
        }
        Plain { id: countW; key: "count"; kind: "count"; prev: music; on: Config.opt.wCountdown; turn: 5 }
        Plain { id: batteryW; key: "battery"; kind: "battery"; prev: countW; on: Config.opt.wBattery; turn: 6 }
        Plain { id: todoW; key: "todo"; kind: "todo"; prev: batteryW; on: Config.opt.wTodo; turn: 7 }
        Plain { id: notesW; key: "notes"; kind: "notes"; prev: todoW; on: Config.opt.wNotes; turn: 8 }
        Movable {
            id: photoW
            key: "photo"
            prev: notesW
            on: Config.opt.wPhoto
            turn: 9
            h: photo.status === Image.Ready ? Math.max(150, Math.min(440, 332 * photo.implicitHeight / Math.max(1, photo.implicitWidth))) : 200
            ClippingRectangle {
                anchors.fill: parent
                radius: 28
                color: Theme.alpha(Theme.base, 0.62)
                Image {
                    id: photo
                    anchors.fill: parent
                    source: Config.opt.photoPath !== "" ? "file://" + Config.opt.photoPath : ""
                    fillMode: Image.PreserveAspectCrop
                    sourceSize.width: 700
                    asynchronous: true
                }
                Pill {
                    visible: photo.status !== Image.Ready && photo.status !== Image.Loading
                    anchors.centerIn: parent
                    icon: "󰋩"
                    text: Lang.t.wPhotoPick
                    onClicked: Actions.openSettings("widgets", Lang.t.wPhoto)
                }
            }
        }
    }

    // right click on a widget: size, hide, settings
    property Item menuFor: null
    function openMenu(w, p) {
        const at = w.mapToItem(null, p.x, p.y)
        menuFor = w
        menu.x = Math.max(8, Math.min(width - menu.width - 8, at.x - menu.width / 2))
        menu.y = Math.max(8, at.y - menu.height - 6)
    }
    Rectangle {
        id: menu
        visible: desk.menuFor !== null
        z: 20
        width: menuRow.implicitWidth + 16
        height: 46
        radius: 23
        color: Theme.surface
        border.width: 1
        border.color: Theme.alpha(Theme.accent, 0.4)
        HoverHandler { id: menuHov }
        Timer { interval: 1800; running: menu.visible && !menuHov.hovered; onTriggered: desk.menuFor = null }
        Row {
            id: menuRow
            anchors.centerIn: parent
            spacing: 4
            Repeater {
                model: [["S", 0.8], ["M", 1], ["L", 1.25]]
                Pill { implicitHeight: 30; text: modelData[0]; primary: desk.menuFor !== null && desk.menuFor.f === modelData[1]; onClicked: desk.setSize(desk.menuFor.key, modelData[1]) }
            }
            Pill {
                implicitHeight: 30
                icon: "󰈉"
                onClicked: {
                    const k = { clock: "wClock", weather: "wWeather", system: "wSystem", calendar: "wCalendar", music: "wMusic", count: "wCountdown", battery: "wBattery", todo: "wTodo", notes: "wNotes", photo: "wPhoto" }[desk.menuFor.key]
                    desk.menuFor = null
                    Config.opt[k] = false
                }
            }
            Pill { implicitHeight: 30; icon: "󰒓"; onClicked: { desk.menuFor = null; Actions.openSettings("widgets") } }
        }
    }
}
