import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import "../core"
import "../services"
import "../ui"

LazyLoader {
    active: Shots.editing !== ""

    FloatingWindow {
        id: win
        title: Lang.t.shotEditor
        implicitWidth: 1040
        implicitHeight: Math.min(720, (Quickshell.screens[0]?.height ?? 900) - 170)
        color: Theme.base
        onVisibleChanged: if (!visible) Shots.editing = ""

        property string tool: "arrow"
        property color ink: "#ff4d5e"
        property int thick: 2          // 1 | 2 | 3
        property var shapes: []        // { tool, x1, y1, x2, y2, pts, text, ink, w }
        property var undone: []
        property var cur: null
        property rect cut: Qt.rect(0, 0, 0, 0)     // crop, empty = whole picture
        readonly property bool hasCut: cut.width > 4 && cut.height > 4
        readonly property real pen: Math.max(4, img.sourceSize.width / 320) * [0.6, 1, 1.9][thick - 1]
        readonly property var tools: [
            { id: "arrow", icon: "󰁜", tip: Lang.t.edArrow }, { id: "rect", icon: "󰢤", tip: Lang.t.edRect },
            { id: "pen", icon: "󰏫", tip: Lang.t.edPen }, { id: "text", icon: "󰊄", tip: Lang.t.edText },
            { id: "blur", icon: "󰾅", tip: Lang.t.edPixel }, { id: "crop", icon: "󰆞", tip: Lang.t.edCrop }
        ]
        readonly property var inks: ["#ff4d5e", "#ffb02e", "#3ddc84", "#3d9bff", "#b26bff", "#ffffff", "#111111"]

        function add(s) {
            undone = []
            shapes = shapes.concat([s])
        }
        function undo() {
            if (typing.visible) { typing.visible = false; return }
            if (shapes.length === 0) { cut = Qt.rect(0, 0, 0, 0); return }
            undone = undone.concat([shapes[shapes.length - 1]])
            shapes = shapes.slice(0, -1)
        }
        function redo() {
            if (undone.length === 0) return
            shapes = shapes.concat([undone[undone.length - 1]])
            undone = undone.slice(0, -1)
        }

        property bool busy: false
        function finish(save) {
            if (busy) return
            commitText()
            busy = true
            const out = Shots.editing.replace(/(-edit)?(-\d+)?\.png$/, "") + "-edit.png"
            const geo = hasCut ? Math.round(cut.width) + "x" + Math.round(cut.height) + "+" + Math.round(cut.x) + "+" + Math.round(cut.y) : ""
            paper.grabToImage(r => {
                const tmp = Quickshell.env("XDG_RUNTIME_DIR") + "/canvas-edit.png"
                if (!r.saveToFile(tmp)) { win.busy = false; return }
                writer.save = save
                writer.command = ["sh", "-c", "[ -n \"$3\" ] && magick \"$1\" -crop \"$3\" +repage \"$1\"; wl-copy < \"$1\"; if [ \"$4\" = 1 ]; then f=\"$2\"; n=2; while [ -e \"$f\" ]; do f=\"${2%.png}-$n.png\"; n=$((n+1)); done; cp \"$1\" \"$f\" && echo \"$f\"; fi; rm -f \"$1\"", "sh", tmp, out, geo, save ? "1" : "0"]
                writer.running = true
            }, Qt.size(img.sourceSize.width, img.sourceSize.height))
        }
        Process {
            id: writer
            property bool save: false
            stdout: StdioCollector { id: wrote }
            onExited: {
                win.busy = false
                IslandState.show(Notifs.add("Canvas", writer.save ? Lang.t.shotTitle : Lang.t.copied, writer.save ? wrote.text.trim().replace(Quickshell.env("HOME"), "~") : Lang.t.edCopiedSub), true)
                Shots.editing = ""
            }
        }

        function commitText() {
            if (!typing.visible) return
            typing.visible = false
            if (typing.text.trim() !== "") add({ tool: "text", x1: typing.x, y1: typing.y, text: typing.text, ink: ink, w: pen })
            typing.text = ""
        }

        Item {
            id: keysItem
            focus: true
            Keys.onPressed: event => {
                const c = event.modifiers & Qt.ControlModifier
                if (event.key === Qt.Key_Escape) Shots.editing = ""
                else if (c && event.key === Qt.Key_Z) event.modifiers & Qt.ShiftModifier ? win.redo() : win.undo()
                else if (c && event.key === Qt.Key_Y) win.redo()
                else if (c && event.key === Qt.Key_C) win.finish(false)
                else if (c && event.key === Qt.Key_S) win.finish(true)
                else return
                event.accepted = true
            }
            Component.onCompleted: forceActiveFocus()
        }

        component Btn: Rectangle {
            id: b
            property string icon: ""
            property bool on: false
            signal hit()
            width: 40
            height: 40
            radius: 14
            color: on ? Theme.accent : bh.hovered ? Theme.surfaceHigh : "transparent"
            opacity: enabled ? 1 : 0.35
            Behavior on color { ColorAnimation { duration: Theme.dur(150) } }
            Icon { anchors.centerIn: parent; text: b.icon; size: 20; hoverable: false; color: b.on ? Theme.base : Theme.text }
            HoverHandler { id: bh }
            TapHandler { onTapped: { Sounds.play("click"); b.hit() } }
        }

        Rectangle {
            id: bar
            width: parent.width
            height: 60
            color: Theme.surface
            Row {
                x: 14
                anchors.verticalCenter: parent.verticalCenter
                spacing: 4
                Repeater {
                    model: win.tools
                    Btn { icon: modelData.icon; on: win.tool === modelData.id; onHit: { win.commitText(); win.tool = modelData.id } }
                }
                Item { width: 10; height: 1 }
                Repeater {
                    model: win.inks
                    Item {
                        width: 28
                        height: 40
                        readonly property bool on: String(win.ink) === modelData
                        Rectangle {
                            anchors.centerIn: parent
                            width: parent.on ? 24 : 18
                            height: width
                            radius: width / 2
                            color: modelData
                            border.width: parent.on ? 3 : 1
                            border.color: parent.on ? Theme.accent : Theme.alpha(Theme.text, 0.25)
                            Behavior on width { NumberAnimation { duration: Theme.dur(160) } }
                        }
                        TapHandler { onTapped: win.ink = modelData }
                    }
                }
                Item { width: 10; height: 1 }
                Repeater {
                    model: 3
                    Btn {
                        width: 32
                        on: win.thick === index + 1
                        onHit: win.thick = index + 1
                        Rectangle { anchors.centerIn: parent; width: 6 + index * 5; height: width; radius: width / 2; color: parent.on ? Theme.base : Theme.text }
                    }
                }
                Item { width: 10; height: 1 }
                Btn { icon: "󰕌"; enabled: win.shapes.length > 0 || win.hasCut; onHit: win.undo() }
                Btn { icon: "󰑎"; enabled: win.undone.length > 0; onHit: win.redo() }
            }
            Row {
                anchors.right: parent.right
                anchors.rightMargin: 14
                anchors.verticalCenter: parent.verticalCenter
                spacing: 8
                Pill { icon: "󰆏"; text: Lang.t.edCopy; onClicked: win.finish(false) }
                Pill { icon: "󰆓"; text: Lang.t.edSave; primary: true; onClicked: win.finish(true) }
            }
        }
        Txt {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 10
            text: (win.tools.find(t => t.id === win.tool) || { tip: "" }).tip
            size: 12
            color: Theme.subtext
        }

        Item {
            id: area
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: bar.bottom
            anchors.bottom: parent.bottom
            anchors.margins: 20
            anchors.bottomMargin: 36
            readonly property real f: Math.min(1, width / Math.max(1, paper.width), height / Math.max(1, paper.height))

            component Mark: Item {
                id: mark
                property var s: null
                readonly property string kind: s ? s.tool : ""
                readonly property real bx: s ? Math.min(s.x1, s.x2 ?? s.x1) : 0
                readonly property real by: s ? Math.min(s.y1, s.y2 ?? s.y1) : 0
                readonly property real bw: s ? Math.abs((s.x2 ?? s.x1) - s.x1) : 0
                readonly property real bh: s ? Math.abs((s.y2 ?? s.y1) - s.y1) : 0

                Loader {
                    active: mark.kind === "blur" && mark.bw > 2 && mark.bh > 2
                    x: mark.bx
                    y: mark.by
                    width: mark.bw
                    height: mark.bh
                    sourceComponent: ShaderEffectSource {
                        readonly property real cell: Math.max(10, img.sourceSize.width / 90)
                        sourceItem: img
                        sourceRect: Qt.rect(mark.bx, mark.by, mark.bw, mark.bh)
                        textureSize: Qt.size(Math.max(1, Math.round(mark.bw / cell)), Math.max(1, Math.round(mark.bh / cell)))
                        smooth: false
                    }
                }
                Rectangle {
                    visible: mark.kind === "rect"
                    x: mark.bx
                    y: mark.by
                    width: mark.bw
                    height: mark.bh
                    radius: mark.s ? mark.s.w * 2 : 0
                    color: "transparent"
                    border.width: mark.s ? mark.s.w : 0
                    border.color: mark.s ? mark.s.ink : "transparent"
                }
                Text {
                    visible: mark.kind === "text"
                    x: mark.bx
                    y: mark.by
                    text: visible ? mark.s.text : ""
                    color: visible ? mark.s.ink : "transparent"
                    font.family: Theme.font
                    font.weight: Font.Bold
                    font.pixelSize: visible ? mark.s.w * 8 : 10
                }
                Shape {
                    visible: mark.kind === "pen" || mark.kind === "arrow"
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {
                        strokeColor: mark.s && (mark.kind === "pen" || mark.kind === "arrow") ? mark.s.ink : "transparent"
                        strokeWidth: mark.s ? mark.s.w : 1
                        fillColor: "transparent"
                        capStyle: ShapePath.RoundCap
                        joinStyle: ShapePath.RoundJoin
                        PathPolyline { path: mark.kind === "pen" ? mark.s.pts : mark.kind === "arrow" ? mark.arrow(mark.s) : [Qt.point(0, 0)] }
                    }
                }
                function arrow(s) {
                    const a = Math.atan2(s.y2 - s.y1, s.x2 - s.x1), l = Math.min(s.w * 6, Math.hypot(s.x2 - s.x1, s.y2 - s.y1) * 0.6)
                    const e = Qt.point(s.x2, s.y2)
                    return [Qt.point(s.x1, s.y1), e, Qt.point(s.x2 - l * Math.cos(a - 0.5), s.y2 - l * Math.sin(a - 0.5)), e, Qt.point(s.x2 - l * Math.cos(a + 0.5), s.y2 - l * Math.sin(a + 0.5))]
                }
            }

            Item {
                id: frame
                anchors.centerIn: parent
                width: paper.width * area.f
                height: paper.height * area.f

                Item {
                    id: paper
                    width: img.sourceSize.width
                    height: img.sourceSize.height
                    scale: area.f
                    transformOrigin: Item.TopLeft
                    clip: true
                    Image { id: img; source: Shots.editing !== "" ? "file://" + Shots.editing : ""; cache: false }
                    Repeater { model: win.shapes; Mark { s: modelData } }
                    Mark { s: win.cur && win.cur.tool !== "crop" ? win.cur : null }
                    TextInput {
                        id: typing
                        HoverHandler { cursorShape: Qt.IBeamCursor }
                        visible: false
                        color: win.ink
                        font.family: Theme.font
                        font.weight: Font.Bold
                        font.pixelSize: win.pen * 8
                        Keys.onReturnPressed: { win.commitText(); keysItem.forceActiveFocus() }
                        Keys.onEscapePressed: { visible = false; text = ""; keysItem.forceActiveFocus() }
                    }
                }

                // crop frame, not part of the picture
                Item {
                    anchors.fill: parent
                    readonly property var c: win.cur && win.cur.tool === "crop" ? Qt.rect(Math.min(win.cur.x1, win.cur.x2), Math.min(win.cur.y1, win.cur.y2), Math.abs(win.cur.x2 - win.cur.x1), Math.abs(win.cur.y2 - win.cur.y1)) : win.cut
                    visible: c.width > 4 && c.height > 4
                    readonly property real l: c.x * area.f
                    readonly property real t: c.y * area.f
                    readonly property real w: c.width * area.f
                    readonly property real h: c.height * area.f
                    Rectangle { width: parent.width; height: parent.t; color: Theme.alpha(Theme.night, 0.7) }
                    Rectangle { y: parent.t + parent.h; width: parent.width; height: parent.height - y; color: Theme.alpha(Theme.night, 0.7) }
                    Rectangle { y: parent.t; width: parent.l; height: parent.h; color: Theme.alpha(Theme.night, 0.7) }
                    Rectangle { x: parent.l + parent.w; y: parent.t; width: parent.width - x; height: parent.h; color: Theme.alpha(Theme.night, 0.7) }
                    Rectangle { x: parent.l; y: parent.t; width: parent.w; height: parent.h; color: "transparent"; border.width: 2; border.color: Theme.accent }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: win.tool === "text" ? Qt.IBeamCursor : Qt.CrossCursor
                    function px(m) { return Math.max(0, Math.min(paper.width, m.x / area.f)) }
                    function py(m) { return Math.max(0, Math.min(paper.height, m.y / area.f)) }
                    onPressed: mouse => {
                        const x = px(mouse), y = py(mouse)
                        if (win.tool === "text") {
                            win.commitText()
                            typing.x = x
                            typing.y = y - win.pen * 5
                            typing.visible = true
                            typing.forceActiveFocus()
                            return
                        }
                        keysItem.forceActiveFocus()
                        win.cur = { tool: win.tool, x1: x, y1: y, x2: x, y2: y, pts: [Qt.point(x, y)], ink: win.ink, w: win.pen }
                    }
                    onPositionChanged: mouse => {
                        if (!win.cur) return
                        const c = Object.assign({}, win.cur)
                        c.x2 = px(mouse)
                        c.y2 = py(mouse)
                        if (c.tool === "pen") c.pts = c.pts.concat([Qt.point(c.x2, c.y2)])
                        win.cur = c
                    }
                    onReleased: {
                        const c = win.cur
                        win.cur = null
                        if (!c || Math.abs(c.x2 - c.x1) + Math.abs(c.y2 - c.y1) < 6 && c.pts.length < 4) return
                        if (c.tool === "crop") win.cut = Qt.rect(Math.min(c.x1, c.x2), Math.min(c.y1, c.y2), Math.abs(c.x2 - c.x1), Math.abs(c.y2 - c.y1))
                        else win.add(c)
                    }
                }
            }
        }
    }
}
