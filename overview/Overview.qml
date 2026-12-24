import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets
import QtQuick
import "../core"
import "../services"
import "../ui"

PanelWindow {
    id: ov
    property bool focusedScreen: Hypr.focusedMonitor === "" || screen.name === Hypr.focusedMonitor
    property bool shown: IslandState.overview && focusedScreen
    property bool loaded: false     // window list is there
    property bool begun: false      // window pictures are there too, the zoom may start
    property int shots: 0
    property var clients: []
    property var mon: ({ x: 0, y: 0, width: screen.width, height: screen.height, scale: 1, active: 1 })
    property var spaces: []
    property int target: 1          // workspace the picture zooms out of and back into
    property int sel: 0
    readonly property int cols: Math.max(1, Math.min(spaces.length, spaces.length > 6 ? 4 : 3))
    readonly property int rows: Math.max(1, Math.ceil(spaces.length / cols))
    readonly property real ratio: mon.width / Math.max(1, mon.height)
    readonly property real cardW: Math.min(560, (width - 120 - 28 * (cols - 1)) / cols, ((height - 190) / rows - 44) * ratio)
    readonly property real cardH: cardW / ratio
    readonly property real k: cardW / Math.max(1, mon.width)
    readonly property string query: search.text.trim().toLowerCase()
    readonly property var hits: query === "" ? [] : clients.filter(c => matches(c))

    // 1 = the workspace fills the screen exactly like the real one, 0 = overview
    property real zoom: 1
    NumberAnimation {
        id: zoomer
        target: ov
        property: "zoom"
        duration: Theme.dur(ov.shown ? 460 : 340)
        easing.type: ov.shown ? Easing.OutCubic : Easing.InOutCubic
        onFinished: if (!ov.shown) { ov.loaded = false; ov.begun = false; ov.clients = []; ov.spaces = [] }
    }
    function go(to) {
        zoomer.stop()
        zoomer.to = to
        zoomer.start()
    }

    visible: shown || loaded
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "canvas-overview"
    WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    onShownChanged: {
        if (shown) {
            search.text = ""
            query1.running = true
            Sounds.play("open")
        } else if (begun) {
            go(1)
        } else {
            loaded = false
        }
    }

    function matches(c) {
        return (c.class + " " + c.title).toLowerCase().indexOf(query) !== -1
    }

    function close() {
        IslandState.overview = false
    }

    function preview(addr) {
        const list = Hyprland.toplevels.values
        const a = addr.replace(/^0x/, "")
        for (let i = 0; i < list.length; i++)
            if (String(list[i].address).replace(/^0x/, "") === a) return list[i].wayland
        return null
    }

    function focusWindow(addr) {
        const c = clients.find(x => x.address === addr)
        if (c) target = c.workspace.id
        Hyprland.dispatch('hl.dsp.focus({ window = "address:' + addr + '" })')
        close()
    }

    function focusSpace(id) {
        target = id
        Hypr.focus(id)
        close()
    }

    function moveWindow(addr, ws) {
        Hyprland.dispatch('hl.dsp.window.move({ workspace = ' + ws + ', window = "address:' + addr + '", follow = false })')
        refresh.restart()
    }

    function closeWindow(addr) {
        Hyprland.dispatch('hl.dsp.window.close({ window = "address:' + addr + '" })')
        refresh.restart()
    }

    Timer {
        id: refresh
        interval: 250
        onTriggered: if (ov.shown) query1.running = true
    }
    Connections {
        target: Hypr
        function onWindowsChanged() { if (ov.shown) refresh.restart() }
    }

    Process {
        id: query1
        command: ["sh", "-c", "hyprctl -j monitors; echo '|||'; hyprctl -j clients"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const p = text.split("|||")
                    const m = JSON.parse(p[0]).find(x => x.name === ov.screen.name)
                    if (m) ov.mon = { x: m.x, y: m.y, width: m.width / m.scale, height: m.height / m.scale, active: m.activeWorkspace.id }
                    const all = JSON.parse(p[1]).filter(c => c.workspace.id > 0 && c.monitor === (m ? m.id : c.monitor) && c.mapped !== false)
                    const ids = all.map(c => c.workspace.id)
                    ids.push(ov.mon.active)
                    const uniq = ids.filter((v, i) => ids.indexOf(v) === i).sort((a, b) => a - b)
                    uniq.push((uniq.length ? uniq[uniq.length - 1] : 0) + 1)
                    // same list = keep the cards, only the windows move
                    if (uniq.join() !== ov.spaces.join()) ov.spaces = uniq
                    if (JSON.stringify(all) !== JSON.stringify(ov.clients)) ov.clients = all
                    if (!ov.loaded) {
                        ov.sel = Math.max(0, uniq.indexOf(ov.mon.active))
                        ov.target = ov.mon.active
                        ov.zoom = 1
                        ov.loaded = true
                        // until the first pictures are there you still see the real windows
                        ov.shots = 0
                        firstShots.restart()
                        ov.check()
                    }
                } catch (e) {}
            }
        }
    }
    Timer {
        id: firstShots
        interval: 350
        onTriggered: ov.begin()
    }
    function check() {
        if (loaded && !begun && shots >= clients.filter(c => c.workspace.id === target).length) Qt.callLater(begin)
    }
    function begin() {
        if (!shown || !loaded || begun) return
        firstShots.stop()
        begun = true
        go(0)
    }

    Rectangle {
        id: shade
        anchors.fill: parent
        color: Theme.alpha(Theme.base, 0.97)
        opacity: Math.min(1, (1 - ov.zoom) * 3)
        visible: ov.begun

        MouseArea {
            anchors.fill: parent
            onClicked: ov.close()
        }
    }

    Field {
        id: search
        visible: ov.begun
        anchors.horizontalCenter: parent.horizontalCenter
        y: 34 - 60 * ov.zoom
        opacity: 1 - ov.zoom
        width: 380
        implicitHeight: 44
        placeholder: "󰍉   " + Lang.t.ovSearch
        input.focus: ov.shown
        input.onTextChanged: {
            if (ov.hits.length > 0) ov.sel = Math.max(0, ov.spaces.indexOf(ov.hits[0].workspace.id))
        }
        input.Keys.onPressed: event => {
            const typing = search.text !== ""
            if (event.key === Qt.Key_Escape) { if (typing) search.text = ""; else ov.close() }
            else if (event.key === Qt.Key_Tab || !typing && event.key === Qt.Key_Right) ov.sel = (ov.sel + 1) % ov.spaces.length
            else if (event.key === Qt.Key_Backtab || !typing && event.key === Qt.Key_Left) ov.sel = (ov.sel - 1 + ov.spaces.length) % ov.spaces.length
            else if (event.key === Qt.Key_Down) ov.sel = Math.min(ov.spaces.length - 1, ov.sel + ov.cols)
            else if (event.key === Qt.Key_Up) ov.sel = Math.max(0, ov.sel - ov.cols)
            else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) { if (ov.hits.length > 0) ov.focusWindow(ov.hits[0].address); else ov.focusSpace(ov.spaces[ov.sel]) }
            else if (!typing && event.key >= Qt.Key_1 && event.key <= Qt.Key_9) ov.focusSpace(event.key - Qt.Key_0)
            else return
            event.accepted = true
        }
    }

    Item {
        id: stage
        visible: ov.loaded
        opacity: ov.begun ? 1 : 0
        width: ov.cols * (ov.cardW + 28) - 28
        height: ov.rows * (ov.cardH + 44) - 14
        x: (ov.width - width) / 2
        y: (ov.height - height) / 2 + 30
        readonly property int at: Math.max(0, ov.spaces.indexOf(ov.target))
        readonly property real cx: x + (at % ov.cols) * (ov.cardW + 28)
        readonly property real cy: y + Math.floor(at / ov.cols) * (ov.cardH + 44)
        transformOrigin: Item.TopLeft
        transform: [
            Translate { x: stage.x; y: stage.y },
            Scale { xScale: 1 + (1 / ov.k - 1) * ov.zoom; yScale: xScale },
            Translate { x: -stage.x - ov.zoom * stage.cx / ov.k; y: -stage.y - ov.zoom * stage.cy / ov.k }
        ]

        Repeater {
            model: ov.spaces
            Item {
                id: card
                required property int modelData
                required property int index
                readonly property bool current: modelData === ov.target
                x: (index % ov.cols) * (ov.cardW + 28)
                y: Math.floor(index / ov.cols) * (ov.cardH + 44)
                width: ov.cardW
                height: ov.cardH + 30
                z: dragging ? 5 : current ? 2 : 1
                property bool dragging: false

                ClippingRectangle {
                    anchors.fill: frame
                    radius: 16 * (1 - (card.current ? ov.zoom : 0))
                    color: Theme.surface
                    Image {
                        anchors.fill: parent
                        visible: Config.wallpaperOn && CurrentTheme.dir !== ""
                        source: visible ? "file://" + CurrentTheme.dir + "/lock.png" : ""
                        fillMode: Image.PreserveAspectCrop
                        sourceSize.width: ov.mon.width
                        asynchronous: false
                        cache: true
                        opacity: card.current ? 0.6 + 0.4 * ov.zoom : 0.6
                    }
                }

                Rectangle {
                    id: frame
                    width: ov.cardW
                    height: ov.cardH
                    radius: 16
                    color: drop.containsDrag ? Theme.alpha(Theme.accent, 0.25) : "transparent"
                    border.width: ov.sel === card.index || card.modelData === ov.mon.active ? 2 : 1
                    border.color: Theme.alpha(ov.sel === card.index ? Theme.accent : Theme.alpha(Theme.accent, card.modelData === ov.mon.active ? 0.6 : 0.2), ov.zoom > 0.5 ? 0 : ov.sel === card.index ? 1 : 0.4)
                    scale: drop.containsDrag ? 1.02 : 1
                    Behavior on scale { NumberAnimation { duration: Theme.dur(160) } }

                    Icon {
                        anchors.centerIn: parent
                        visible: !ov.clients.some(c => c.workspace.id === card.modelData)
                        opacity: 1 - ov.zoom
                        text: "󰐕"
                        size: 30
                        color: Theme.subtext
                        hoverable: false
                    }

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        onEntered: ov.sel = card.index
                        onClicked: ov.focusSpace(card.modelData)
                    }

                    DropArea {
                        id: drop
                        anchors.fill: parent
                        keys: ["canvas-window"]
                        onDropped: drag => ov.moveWindow(drag.source.addr, card.modelData)
                    }

                    Repeater {
                        model: ov.clients.filter(c => c.workspace.id === card.modelData)
                        Item {
                            id: winItem
                            required property var modelData
                            readonly property string addr: modelData.address
                            readonly property real homeX: (modelData.at[0] - ov.mon.x) * ov.k
                            readonly property real homeY: (modelData.at[1] - ov.mon.y) * ov.k
                            readonly property bool dim: ov.query !== "" && !ov.matches(modelData)
                            x: homeX
                            y: homeY
                            width: Math.max(24, modelData.size[0] * ov.k)
                            height: Math.max(18, modelData.size[1] * ov.k)
                            z: dragArea.drag.active ? 10 : modelData.floating ? 2 : 1
                            opacity: dim ? 0.2 : 1
                            Behavior on opacity { NumberAnimation { duration: Theme.dur(160) } }
                            Drag.active: dragArea.drag.active
                            Drag.keys: ["canvas-window"]
                            Drag.source: winItem
                            Drag.hotSpot.x: width / 2
                            Drag.hotSpot.y: height / 2

                            ClippingRectangle {
                                anchors.fill: parent
                                radius: Math.max(HyprConf.win.round * ov.k, 6 * (1 - ov.zoom))
                                color: shot.hasContent ? "transparent" : Theme.surfaceHigh
                                border.width: ov.zoom < 0.4 && (hoverW.hovered || ov.query !== "" && !winItem.dim) ? 2 : 0
                                border.color: Theme.accent
                                contentUnderBorder: true

                                ScreencopyView {
                                    id: shot
                                    anchors.fill: parent
                                    captureSource: ov.visible ? ov.preview(winItem.addr) : null
                                    live: ov.shown
                                    paintCursor: false
                                    onHasContentChanged: if (hasContent && card.current) { ov.shots++; ov.check() }
                                }

                                IconImage {
                                    anchors.centerIn: parent
                                    visible: !shot.hasContent
                                    implicitSize: Math.min(36, parent.height * 0.6)
                                    source: Quickshell.iconPath(DesktopEntries.heuristicLookup(winItem.modelData.class)?.icon ?? winItem.modelData.class, "application-x-executable")
                                }
                            }
                            HoverHandler { id: hoverW }

                            MouseArea {
                                id: dragArea
                                anchors.fill: parent
                                hoverEnabled: true
                                acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                                drag.target: winItem
                                drag.onActiveChanged: card.dragging = drag.active
                                onEntered: ov.sel = card.index
                                onReleased: mouse => {
                                    if (mouse.button === Qt.MiddleButton) { ov.closeWindow(winItem.addr); return }
                                    const moved = Math.abs(winItem.x - winItem.homeX) + Math.abs(winItem.y - winItem.homeY) > 12
                                    if (moved) winItem.Drag.drop()
                                    winItem.x = Qt.binding(() => winItem.homeX)
                                    winItem.y = Qt.binding(() => winItem.homeY)
                                    if (!moved) ov.focusWindow(winItem.addr)
                                }
                            }

                            Rectangle {
                                visible: hoverW.hovered && !dragArea.drag.active && ov.zoom < 0.2
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.margins: 6
                                width: 24
                                height: 24
                                radius: 12
                                color: closeArea.containsMouse ? "#e5484d" : Theme.alpha(Theme.night, 0.75)
                                Icon { anchors.centerIn: parent; text: "󰅖"; size: 14; hoverable: false; color: "#ffffff" }
                                MouseArea {
                                    id: closeArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onClicked: ov.closeWindow(winItem.addr)
                                }
                            }
                        }
                    }
                }

                Txt {
                    anchors.horizontalCenter: frame.horizontalCenter
                    anchors.top: frame.bottom
                    anchors.topMargin: 8
                    opacity: 1 - ov.zoom
                    text: card.modelData
                    size: 13
                    weight: card.modelData === ov.mon.active ? Font.Bold : Font.Normal
                    color: card.modelData === ov.mon.active ? Theme.accent : Theme.subtext
                }
            }
        }
    }
}
