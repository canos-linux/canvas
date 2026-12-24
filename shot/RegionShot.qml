import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import QtQuick
import "../core"
import "../ui"
import "../services"

PanelWindow {
    id: shot
    property real ax: 0
    property real ay: 0
    property real bx: 0
    property real by: 0
    property bool dragging: false
    readonly property bool picking: IslandState.shotMode === "color"
    readonly property var modes: [
        { id: "shot", icon: "󰹑", name: Lang.t.shotModeShot },
        { id: "text", icon: "󰊄", name: Lang.t.shotText },
        { id: "color", icon: "󰈊", name: Lang.t.shotModeColor },
        { id: "record", icon: "󰻃", name: Lang.t.shotModeRecord }
    ]
    readonly property real sx: Math.min(ax, bx)
    readonly property real sy: Math.min(ay, by)
    readonly property real sw: Math.abs(ax - bx)
    readonly property real sh: Math.abs(ay - by)

    visible: IslandState.shooting
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "canvas-shot"
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    onVisibleChanged: {
        dragging = false
        ax = ay = bx = by = 0
        if (visible) focusTimer.restart()
    }

    Timer {
        id: focusTimer
        interval: 60
        onTriggered: keys.forceActiveFocus()
    }

    function capture(full) {
        const g = full
            ? Math.round(screen.x) + "," + Math.round(screen.y) + " " + screen.width + "x" + screen.height
            : Math.round(screen.x + sx) + "," + Math.round(screen.y + sy) + " " + Math.round(sw) + "x" + Math.round(sh)
        const mode = IslandState.shotMode
        IslandState.shooting = false
        if (mode === "record") Recorder.startGeometry(g)
        else if (mode === "text") Shots.read(g)
        else Shots.capture(g)
    }

    Item {
        id: keys
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: Shots.done()
    }

    Rectangle {
        anchors.fill: parent
        visible: !shot.dragging && !shot.picking
        color: Qt.rgba(0, 0, 0, 0.35)
    }

    Item {
        anchors.fill: parent
        visible: shot.dragging
        Rectangle { x: 0; y: 0; width: parent.width; height: shot.sy; color: Qt.rgba(0, 0, 0, 0.45) }
        Rectangle { x: 0; y: shot.sy + shot.sh; width: parent.width; height: parent.height - shot.sy - shot.sh; color: Qt.rgba(0, 0, 0, 0.45) }
        Rectangle { x: 0; y: shot.sy; width: shot.sx; height: shot.sh; color: Qt.rgba(0, 0, 0, 0.45) }
        Rectangle { x: shot.sx + shot.sw; y: shot.sy; width: parent.width - shot.sx - shot.sw; height: shot.sh; color: Qt.rgba(0, 0, 0, 0.45) }

        Rectangle {
            x: shot.sx - 1
            y: shot.sy - 1
            width: shot.sw + 2
            height: shot.sh + 2
            color: "transparent"
            radius: 4
            border.width: 2
            border.color: Theme.accent
        }

        Rectangle {
            x: Math.min(shot.sx, parent.width - width - 8)
            y: shot.sy + shot.sh + 8 + height > parent.height ? shot.sy - height - 8 : shot.sy + shot.sh + 8
            width: sizeTxt.implicitWidth + 20
            height: 26
            radius: 13
            color: Theme.accent
            Txt {
                id: sizeTxt
                anchors.centerIn: parent
                text: Math.round(shot.sw) + " × " + Math.round(shot.sh)
                size: 12
                weight: Font.DemiBold
                color: Theme.base
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.CrossCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onPressed: mouse => {
            if (mouse.button === Qt.RightButton) {
                Shots.done()
                return
            }
            if (shot.picking) { if (loupe.ready) Shots.picked(loupe.ink); return }
            shot.ax = shot.bx = mouse.x
            shot.ay = shot.by = mouse.y
            shot.dragging = true
        }
        onPositionChanged: mouse => {
            if (!shot.dragging || shot.picking) return
            shot.bx = mouse.x
            shot.by = mouse.y
        }
        onReleased: mouse => {
            if (!shot.dragging) return
            shot.dragging = false
            shot.capture(shot.sw < 6 || shot.sh < 6)
        }
    }

    // color picker: still picture, magnifier at the mouse
    Item {
        anchors.fill: parent
        visible: shot.picking && Shots.frozen !== ""
        HoverHandler { id: at }
        Image {
            id: still
            anchors.fill: parent
            source: parent.visible ? "file://" + Shots.frozen + "/" + shot.screen.name + ".png" : ""
            cache: false
        }
        Item {
            id: loupe
            readonly property real f: still.sourceSize.width / Math.max(1, still.width)
            readonly property int px: Math.min(still.sourceSize.width - 1, Math.floor(at.point.position.x * f))
            readonly property int py: Math.min(still.sourceSize.height - 1, Math.floor(at.point.position.y * f))
            property color ink: "black"
            readonly property bool ready: still.status === Image.Ready && at.hovered
            visible: ready
            width: 150
            height: 190
            x: at.point.position.x + 26 + width > shot.width ? at.point.position.x - width - 26 : at.point.position.x + 26
            y: Math.max(8, Math.min(shot.height - height - 8, at.point.position.y - 75))
            onPxChanged: probe.requestPaint()
            onPyChanged: probe.requestPaint()

            // one pixel of the picture, read back as a color
            Canvas {
                id: probe
                width: 1
                height: 1
                opacity: 0.01
                readonly property url src: still.source
                onSrcChanged: if (String(src) !== "") loadImage(src)
                onImageLoaded: requestPaint()
                onPaint: {
                    if (!isImageLoaded(src)) return
                    const c = getContext("2d")
                    c.reset()
                    c.drawImage(src, -loupe.px, -loupe.py)
                    const d = c.getImageData(0, 0, 1, 1).data
                    loupe.ink = Qt.rgba(d[0] / 255, d[1] / 255, d[2] / 255, 1)
                }
            }
            Rectangle {
                width: 150
                height: 150
                radius: 75
                color: Theme.night
                ClippingRectangle {
                    anchors.fill: parent
                    radius: 75
                    color: Theme.night
                    ShaderEffectSource {
                        anchors.fill: parent
                        sourceItem: still
                        // 15 pixels around the mouse
                        sourceRect: Qt.rect((loupe.px - 7) / loupe.f, (loupe.py - 7) / loupe.f, 15 / loupe.f, 15 / loupe.f)
                        textureSize: Qt.size(15, 15)
                        smooth: false
                    }
                }
                Rectangle { anchors.centerIn: parent; width: 12; height: 12; color: "transparent"; border.width: 2; border.color: "#ffffff" }
                Rectangle { anchors.fill: parent; radius: 75; color: "transparent"; border.width: 6; border.color: loupe.ink }
                Rectangle { anchors.fill: parent; anchors.margins: -2; radius: 77; color: "transparent"; border.width: 2; border.color: "#ffffff"; opacity: 0.8 }
            }
            Rectangle {
                y: 158
                anchors.horizontalCenter: parent.horizontalCenter
                width: code.implicitWidth + 24
                height: 28
                radius: 14
                color: Theme.panel
                Txt { id: code; anchors.centerIn: parent; text: Shots.format(loupe.ink); size: 13; weight: Font.DemiBold }
            }
        }
    }

    // what to do with the area
    Rectangle {
        visible: !shot.dragging
        anchors.horizontalCenter: parent.horizontalCenter
        y: 24
        width: chips.implicitWidth + 16
        height: 48
        radius: 24
        color: Theme.panel
        border.width: 1
        border.color: Theme.alpha(Theme.accent, 0.75)
        MouseArea { anchors.fill: parent }
        Row {
            id: chips
            anchors.centerIn: parent
            spacing: 4
            Repeater {
                model: shot.modes
                Pill {
                    icon: modelData.icon
                    text: modelData.name
                    primary: IslandState.shotMode === modelData.id
                    onClicked: {
                        if (modelData.id === IslandState.shotMode) return
                        if (modelData.id === "color") { IslandState.shooting = false; Shots.freeze() }
                        else { Shots.frozen = ""; IslandState.shotMode = modelData.id }
                    }
                }
            }
        }
        Txt {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.bottom
            anchors.topMargin: 8
            text: shot.picking ? Lang.t.pickHint : Lang.t.shotHint
            size: 13
            color: "#ffffff"
            style: Text.Outline
            styleColor: Qt.rgba(0, 0, 0, 0.5)
        }
    }
}
