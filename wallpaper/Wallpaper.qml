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

    function change() {
        if (dir === shownDir) return
        reveal.stop()
        if (shownDir === "" || !circle || !visible) {
            coming.source = ""
            shownDir = dir
        } else if (dir !== "") {
            coming.source = "file://" + dir + "/lock.png"
            if (coming.status === Image.Ready) reveal.start()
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
            // new picture is painted: the circle on top can go
            onStatusChanged: if (status === Image.Ready && !reveal.running) coverOff.restart()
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
        onTriggered: if (!reveal.running && wall.shownDir === wall.dir) coming.source = ""
    }

    // theme change: the new picture opens as a circle out of the island
    Image {
        id: coming
        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        visible: false
        onStatusChanged: {
            if (status === Image.Ready && wall.dir !== wall.shownDir) reveal.start()
            else if (status === Image.Error) wall.shownDir = wall.dir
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
                to: Math.hypot(wall.width / 2, wall.height) + 80
                duration: Theme.dur(1100)
                easing.type: Easing.InOutCubic
            }
            ScriptAction { script: wall.shownDir = wall.dir }
        }
    }
}
