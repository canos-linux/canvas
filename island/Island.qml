import Quickshell
import Quickshell.Wayland
import QtQuick
import "../core"
import "../services"

PanelWindow {
    id: win
    property bool expanded: IslandState.expandedScreen === screen.name
    property bool hovered: hover.hovered
    property bool focusedScreen: Hypr.focusedMonitor === "" || screen.name === Hypr.focusedMonitor
    property string overlay: focusedScreen ? IslandState.overlay : ""
    property string mode: overlay !== "" ? overlay : expanded ? "center" : IslandState.temp !== "" ? IslandState.temp : Recorder.active ? "rec" : IslandState.timerLeft > 0 ? "timer" : Media.recent && Media.player ? (hovered ? "musicbig" : "music") : "idle"
    property bool hidden: Gaming.hidesIsland && (mode === "idle" || mode === "music" || mode === "timer" || mode === "game")
    readonly property string look: Config.opt.islandStyle
    readonly property real k: Config.opt.islandScale
    readonly property var small: ["idle", "music", "rec", "timer", "game", "volume", "brightness", "ws", "notif", "mic", "color", "charge", "btdev"]
    readonly property bool compact: small.indexOf(mode) !== -1
    readonly property real barH: Math.round(38 * k)
    property var sizes: ({
        idle: [hovered && Config.opt.hoverDate ? 250 : 130, 38],
        music: [400, 50],
        musicbig: [440, 168],
        rec: [230, 40],
        timer: [220, 40],
        game: [300, 44],
        quick: [510, 72],
        clip: [660, 480],
        keys: [920, 590],
        volume: [310, 44],
        brightness: [310, 44],
        ws: [200, 38],
        notif: [370, 96],
        center: [500, IslandState.centerHeight],
        launcher: [640, 66 + IslandState.launcherRows * 54 + (IslandState.launcherRows > 0 ? 8 : 0) + 52],
        themes: [960, 420],
        power: [480, 150],
        wifi: [480, IslandState.panelHeight],
        bt: [480, IslandState.panelHeight],
        btdev: [380, 72],
        audio: [480, IslandState.panelHeight],
        mic: [270, 44],
        color: [330, 46],
        charge: [300, 52],
        polkit: [460, 236]
    })

    anchors {
        top: true
        left: true
        right: true
    }
    implicitHeight: Math.max(640, Math.min(900, screen.height - 60))
    exclusiveZone: look === "bar" ? barH : look === "notch" ? barH + 6 : barH + 16
    color: "transparent"
    property Region islandRegion: Region {
        item: island
        Region { item: win.look === "bar" ? bar : null }
    }
    property Region noRegion: Region {}
    mask: hidden ? noRegion : islandRegion
    WlrLayershell.namespace: "canvas"
    WlrLayershell.keyboardFocus: overlay !== "" ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    function setExpanded(v) {
        IslandState.expandedScreen = v ? screen.name : ""
    }

    onOverlayChanged: if (overlay !== "") setExpanded(false)
    onExpandedChanged: {
        Sys.active = expanded
        if (expanded) Brightness.refresh()
    }

    component View: Item {
        id: view
        property bool on: false
        // small states grow with the island size, big panels keep theirs
        readonly property real f: win.compact ? win.k : 1
        width: parent.width / f
        height: parent.height / f
        x: (parent.width - width) / 2
        y: (parent.height - height) / 2
        opacity: on ? 1 : 0
        scale: f * (on ? 1 : 0.9)
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: Theme.dur(view.on ? 320 : 150); easing.type: Easing.InOutQuad } }
        Behavior on scale { NumberAnimation { duration: Theme.dur(420); easing.type: Theme.spring } }
    }

    // login and unlock: the island drops in from the top
    property real drop: IslandState.desktopIn ? 0 : 1
    Behavior on drop { enabled: IslandState.desktopIn; NumberAnimation { duration: Theme.dur(700); easing.type: Theme.spring; easing.overshoot: 1.3 } }

    BarView {
        id: bar
        visible: win.look === "bar" && !win.hidden
        win: win
        k: win.k
        width: parent.width
        height: win.barH
        y: -win.barH * win.drop
    }

    // notch: small round corners towards the edge
    component Ear: Canvas {
        property bool mirror: false
        width: 14
        height: 14
        y: island.y
        visible: win.look === "notch" && island.opacity > 0
        property color ink: Theme.panel
        onInkChanged: requestPaint()
        onPaint: {
            const c = getContext("2d")
            c.reset()
            c.fillStyle = ink
            c.beginPath()
            if (mirror) { c.moveTo(0, 0); c.lineTo(14, 0); c.arc(14, 14, 14, -Math.PI / 2, Math.PI, true) }
            else { c.moveTo(14, 0); c.lineTo(0, 0); c.arc(0, 14, 14, -Math.PI / 2, 0, false) }
            c.closePath()
            c.fill()
        }
    }
    Ear { x: island.x - 14 }
    Ear { x: island.x + island.width; mirror: true }

    Rectangle {
        id: island
        anchors.horizontalCenter: parent.horizontalCenter
        y: (win.look === "pill" ? 8 : win.look === "bar" && win.mode !== "idle" ? 5 : 0) - win.drop * 80
        width: Math.min(win.width - 16, win.sizes[win.mode][0] * (win.compact ? win.k : 1))
        height: win.sizes[win.mode][1] * (win.compact ? win.k : 1)
        topLeftRadius: win.look === "notch" ? 0 : radius
        topRightRadius: win.look === "notch" ? 0 : radius
        opacity: win.hidden ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: Theme.dur(250) } }
        radius: win.mode === "clip" || win.mode === "keys" || win.mode === "musicbig" || win.mode === "center" || win.mode === "themes" || win.mode === "power" || win.mode === "wifi" || win.mode === "bt" || win.mode === "audio" || win.mode === "polkit" ? 32 : win.mode === "launcher" ? 28 : win.look === "notch" ? Math.min(20, height / 2) : height / 2
        color: win.look === "bar" && win.mode === "idle" ? "transparent" : Theme.panel
        border.width: win.look === "notch" || win.look === "bar" && win.mode === "idle" ? 0 : 1
        border.color: Theme.alpha(Theme.accent, win.mode === "idle" && !win.hovered ? 0.3 : 0.75)
        clip: true

        Behavior on width { NumberAnimation { duration: Theme.dur(560); easing.type: Theme.spring; easing.overshoot: 1.4 } }
        Behavior on height { NumberAnimation { duration: Theme.dur(560); easing.type: Theme.spring; easing.overshoot: 1.4 } }
        Behavior on radius { NumberAnimation { duration: Theme.dur(400) } }
        Behavior on border.color { ColorAnimation { duration: 300 } }
        Behavior on color { ColorAnimation { duration: 300 } }

        HoverHandler { id: hover }
        MouseArea {
            anchors.fill: parent
            enabled: !win.expanded && win.overlay === ""
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: mouse => {
                if (mouse.button === Qt.RightButton) {
                    IslandState.toggleOverlay("quick")
                } else if (win.mode === "rec") {
                    Recorder.stop()
                } else {
                    Sounds.play("open")
                    win.setExpanded(true)
                }
            }
        }

        View { on: win.mode === "idle"; IdleView { anchors.fill: parent; hovered: win.hovered && Config.opt.hoverDate } }
        View { on: win.mode === "music"; MusicView { anchors.fill: parent } }
        View { on: win.mode === "musicbig"; MusicBigView { anchors.fill: parent } }
        View { on: win.mode === "rec"; RecView { anchors.fill: parent } }
        View { on: win.mode === "timer"; TimerView { anchors.fill: parent } }
        View { on: win.mode === "game"; GameView { anchors.fill: parent } }
        View { on: win.mode === "quick"; QuickView { anchors.fill: parent; win: win } }
        View { on: win.mode === "clip"; ClipView { anchors.fill: parent; active: win.mode === "clip" } }
        View { on: win.mode === "keys"; KeysView { anchors.fill: parent; active: win.mode === "keys" } }
        View { on: win.mode === "volume"; VolumeView { anchors.fill: parent } }
        View { on: win.mode === "brightness"; BrightnessView { anchors.fill: parent } }
        View { on: win.mode === "ws"; WsView { anchors.fill: parent } }
        View { on: win.mode === "notif"; NotifView { anchors.fill: parent } }
        View { on: win.mode === "center"; CenterView { anchors.fill: parent; win: win } }
        View { on: win.mode === "launcher"; LauncherView { anchors.fill: parent; active: win.mode === "launcher" } }
        View { on: win.mode === "themes"; ThemesView { anchors.fill: parent; active: win.mode === "themes" } }
        View { on: win.mode === "power"; PowerView { anchors.fill: parent; active: win.mode === "power" } }
        View { on: win.mode === "wifi"; WifiView { anchors.fill: parent; win: win; active: win.mode === "wifi" } }
        View { on: win.mode === "bt"; BtView { anchors.fill: parent; win: win; active: win.mode === "bt" } }
        View { on: win.mode === "btdev"; BtPopView { anchors.fill: parent } }
        View { on: win.mode === "polkit"; AuthView { anchors.fill: parent; active: win.mode === "polkit" } }
        View { on: win.mode === "charge"; ChargeView { anchors.fill: parent } }
        View { on: win.mode === "color"; ColorView { anchors.fill: parent } }
        View { on: win.mode === "mic"; MicView { anchors.fill: parent } }
        View { on: win.mode === "audio"; AudioView { anchors.fill: parent; win: win; active: win.mode === "audio" } }
    }
}
