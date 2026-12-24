import Quickshell
import Quickshell.Wayland
import QtQuick
import QtMultimedia
import "../core"
import "../services"

PanelWindow {
    id: wall
    property bool busy: Hypr.busy[screen.name] === true
    readonly property string dir: CurrentTheme.dir
    property string shownDir: ""   // the theme you see; dir is the one that is coming
    readonly property bool circle: Config.opt.themeCircle && Theme.speed > 0

    visible: Config.wallpaperOn
    color: Theme.night
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.namespace: "canvas-wallpaper"

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    property string comingDir: ""  // the theme in the circle

    function change() {
        // a circle on its way is finished first, settle() then calls again for the newest theme
        if (comingDir !== "" && (reveal.running || comingDir === shownDir)) return
        drop()
        if (dir === shownDir || dir === "") return
        if (shownDir === "" || !circle || !visible) {
            shownDir = dir
            return
        }
        comingDir = dir
        coming.source = "file://" + dir + "/lock.png"
        open()
    }
    function open() {
        if (coming.status === Image.Ready && comingDir !== "" && comingDir !== shownDir && !reveal.running) reveal.start()
    }
    // the picture may come out of the cache at once, without a status change: the timer runs in any case
    function shown() {
        shownDir = comingDir
        coverOff.restart()
    }
    function drop() {
        coming.source = ""
        comingDir = ""
        circleFx.radius = 0
    }
    // the picture below is painted: the circle on top can go
    function settle() {
        if (!reveal.running && comingDir !== "" && comingDir === shownDir && base.status !== Image.Loading) {
            drop()
            change()
        }
    }
    onDirChanged: Qt.callLater(change)
    Component.onCompleted: change()

    Item {
        anchors.fill: parent
        // first picture fades in out of the login color
        opacity: base.status === Image.Ready || wall.shownDir === "" ? 1 : 0
        Behavior on opacity { enabled: !IslandState.desktopIn; NumberAnimation { duration: Theme.dur(700); easing.type: Easing.InOutQuad } }

        Image {
            id: base
            anchors.fill: parent
            source: wall.shownDir !== "" ? "file://" + wall.shownDir + "/lock.png" : ""
            fillMode: Image.PreserveAspectCrop
            retainWhileLoading: true
            asynchronous: true
            onStatusChanged: if (status !== Image.Loading) coverOff.restart()
        }

        Video {
            id: video
            anchors.fill: parent
            readonly property bool wanted: CurrentTheme.hasVideo && wall.shownDir === wall.dir && wall.dir !== ""
            visible: wanted
            source: wanted ? "file://" + wall.shownDir + "/wallpaper.mp4" : ""
            fillMode: VideoOutput.PreserveAspectCrop
            loops: MediaPlayer.Infinite
            muted: true
            autoPlay: true
            opacity: playbackState === MediaPlayer.StoppedState ? 0 : 1
            Behavior on opacity { NumberAnimation { duration: 400 } }

            property bool shouldPlay: !wall.busy && !Gaming.active
            onErrorOccurred: (error, errorString) => console.warn("wallpaper video:", wall.screen.name, errorString)
            // new theme = new file: autoPlay only works on the first load
            onSourceChanged: if (source != "" && shouldPlay) startLater.restart()
            property Timer startLater: Timer {
                interval: 100
                onTriggered: if (video.shouldPlay) video.play()
            }
            onShouldPlayChanged: shouldPlay ? play() : pause()
        }
    }

    Timer {
        id: coverOff
        interval: 80
        onTriggered: wall.settle()
    }

    // theme change: the new picture opens as a circle out of the island
    Image {
        id: coming
        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        visible: false
        onStatusChanged: {
            if (status === Image.Ready) wall.open()
            else if (status === Image.Error) wall.shown()
        }
    }
    ShaderEffect {
        id: circleFx
        anchors.fill: parent
        visible: coming.status === Image.Ready
        property var source: ShaderEffectSource { sourceItem: coming; live: false; sourceRect: Qt.rect(0, 0, wall.width, wall.height) }
        property real radius: 0
        property real soft: 60
        property real glow: 0.5
        property vector2d center: Qt.vector2d(wall.width / 2, 27)
        property vector2d size: Qt.vector2d(wall.width, wall.height)
        property color tint: Theme.wallAccent
        fragmentShader: Qt.resolvedUrl("../shaders/reveal.frag.qsb")

        SequentialAnimation {
            id: reveal
            ScriptAction { script: { circleFx.radius = 0; circleFx.source.scheduleUpdate() } }
            NumberAnimation {
                target: circleFx
                property: "radius"
                from: 0
                // the glow reaches 5 * soft inwards, it has to leave the corners too
                to: Math.hypot(wall.width / 2, wall.height) + circleFx.soft * 5
                duration: Theme.dur(1100)
                easing.type: Easing.InOutCubic
            }
            ScriptAction { script: wall.shown() }
        }
    }
}
