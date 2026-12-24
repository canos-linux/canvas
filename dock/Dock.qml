import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import QtQuick
import "../core"
import "../services"
import "../ui"

PanelWindow {
    id: win
    readonly property string side: Config.opt.dockPos
    readonly property bool flat: side === "bottom"          // icons next to each other
    readonly property int unit: Config.opt.dockSize
    readonly property int pad: 8
    readonly property bool edge: Config.opt.dockLook === "edge"
    readonly property int gap: edge ? 0 : 10
    readonly property int thick: unit + pad * 2 + 4
    readonly property bool hides: Config.opt.dockHide === "always" || Config.opt.dockHide === "windows" && Hypr.filled[screen.name] === true
    property bool peek: false
    readonly property bool out: IslandState.desktopIn && !Gaming.active && (!hides || peek || menuFor !== null || dragId !== "")
    property var menuFor: null
    property string dragId: ""
    property real mouseAt: -1      // along the dock, in window coordinates
    property string hint: ""
    property real hintAt: 0

    color: "transparent"
    exclusionMode: ExclusionMode.Normal
    exclusiveZone: Config.opt.dockHide === "never" && !Gaming.active ? thick + gap : 0
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "canvas-dock"
    anchors {
        bottom: true
        left: win.side !== "right"
        right: win.side !== "left"
        top: win.side !== "bottom"
    }
    implicitWidth: 320
    implicitHeight: 320
    mask: Region {
        Region { item: win.out ? dockBox : strip }
        Region { item: menu.visible ? menu : null }
    }

    Item {
        id: strip
        x: win.side === "right" ? parent.width - width : win.flat ? (parent.width - width) / 2 : 0
        y: win.flat ? parent.height - height : (parent.height - height) / 2
        width: win.flat ? dockBox.width : 4
        height: win.flat ? 4 : dockBox.height
        HoverHandler { onHoveredChanged: if (hovered) { hideLater.stop(); win.peek = true } }
    }
    Timer {
        id: hideLater
        interval: 450
        onTriggered: { win.peek = false; win.menuFor = null }
    }

    Rectangle {
        id: dockBox
        readonly property real len: (win.flat ? row.width : row.height) + win.pad * 2
        width: win.flat ? len : win.thick
        height: win.flat ? win.thick : len
        x: win.flat ? (win.width - width) / 2 : win.side === "left" ? win.gap - slide : win.width - width - win.gap + slide
        y: win.flat ? win.height - height - win.gap + slide : (win.height - height) / 2
        property real slide: win.out ? 0 : win.thick + win.gap + 30
        Behavior on slide { NumberAnimation { duration: Theme.dur(420); easing.type: win.out ? Theme.spring : Easing.InCubic; easing.overshoot: 1.1 } }
        visible: slide < win.thick + win.gap + 29
        radius: Math.min(26, win.unit * 0.46)
        topLeftRadius: win.edge && win.side === "left" ? 0 : radius
        bottomLeftRadius: win.edge && win.side !== "right" ? 0 : radius
        topRightRadius: win.edge && win.side === "right" ? 0 : radius
        bottomRightRadius: win.edge && win.side !== "left" ? 0 : radius
        color: Theme.alpha(Theme.base, Config.opt.glass ? Config.opt.glassOpacity : 0.88)
        border.width: 1
        border.color: Theme.alpha(Theme.accent, 0.28)

        HoverHandler {
            id: over
            onPointChanged: if (hovered) win.mouseAt = win.flat ? point.scenePosition.x : point.scenePosition.y
            onHoveredChanged: {
                if (hovered) { hideLater.stop(); win.peek = true }
                else { win.mouseAt = -1; win.hint = ""; if (!menuHover.hovered) hideLater.restart() }
            }
        }

        component Spot: Item {
            id: spot
            property int slot: 0
            // distance to the mouse from the resting place, so nothing jumps while icons grow
            readonly property real rest: (win.flat ? win.width : win.height) / 2 + (slot - (row.slots - 1) / 2) * (win.unit + 6)
            readonly property real near: Config.opt.dockZoom && over.hovered && win.dragId === "" && Theme.speed > 0 ? Math.max(0, 1 - Math.abs(win.mouseAt - rest) / (win.unit * 2.4)) : 0
            property real grow: 1 + 0.5 * near * near * (3 - 2 * near)
            Behavior on grow { NumberAnimation { duration: 90 } }
            width: win.flat ? win.unit * grow : win.unit
            height: win.flat ? win.unit : win.unit * grow
        }

        Grid {
            id: row
            readonly property int slots: (Config.opt.dockApps ? 1 : 0) + Apps.items.length
            columns: win.flat ? 99 : 1
            spacing: 6
            x: win.flat ? win.pad : (win.thick - win.unit) / 2
            y: win.flat ? (win.thick - win.unit) / 2 : win.pad

            Spot {
                visible: Config.opt.dockApps
                Rectangle {
                    x: win.side === "right" ? parent.width - width : 0
                    y: win.flat ? parent.height - height : 0
                    width: win.unit * parent.grow
                    height: width
                    radius: width * 0.3
                    color: ah.hovered ? Theme.accent : Theme.alpha(Theme.accent, 0.18)
                    Behavior on color { ColorAnimation { duration: Theme.dur(160) } }
                    Icon { anchors.centerIn: parent; text: "󰀻"; size: parent.width * 0.52; hoverable: false; color: ah.hovered ? Theme.base : Theme.accent }
                    HoverHandler { id: ah; onHoveredChanged: if (hovered) win.showHint(Lang.t.dockAppsTitle, parent) }
                    TapHandler { onTapped: IslandState.toggleOverlay("launcher") }
                }
            }

            Repeater {
                model: Apps.items
                Spot {
                    id: app
                    required property var modelData
                    required property int index
                    readonly property var entry: DesktopEntries.byId(modelData.id)
                    readonly property bool active: modelData.windows.some(w => w.activated)
                    slot: index + (Config.opt.dockApps ? 1 : 0)
                    z: win.dragId === modelData.id ? 5 : 0

                    Item {
                        id: pic
                        x: win.side === "right" ? parent.width - width : 0
                        y: win.flat ? parent.height - height : 0
                        width: win.unit * app.grow
                        height: width
                        transform: Translate { id: hop }
                        opacity: win.dragId === app.modelData.id ? 0.75 : 1
                        IconImage {
                            anchors.fill: parent
                            anchors.margins: parent.width * 0.06
                            source: Quickshell.iconPath(app.entry?.icon || app.modelData.id, "application-x-executable")
                            asynchronous: true
                        }
                        SequentialAnimation {
                            id: bounce
                            loops: 2
                            NumberAnimation { target: hop; property: win.flat ? "y" : "x"; to: win.side === "left" ? 14 : -14; duration: Theme.dur(180); easing.type: Easing.OutQuad }
                            NumberAnimation { target: hop; property: win.flat ? "y" : "x"; to: 0; duration: Theme.dur(240); easing.type: Easing.OutBounce }
                        }
                    }
                    // dots: open windows
                    Grid {
                        columns: win.flat ? 3 : 1
                        spacing: 3
                        x: win.flat ? (parent.width - width) / 2 : win.side === "left" ? -7 : parent.width + 3
                        y: win.flat ? parent.height + 2 : (parent.height - height) / 2
                        Repeater {
                            model: Math.min(3, app.modelData.windows.length)
                            Rectangle { width: win.flat && app.active && index === 0 ? 10 : 4; height: !win.flat && app.active && index === 0 ? 10 : 4; radius: 2; color: app.active ? Theme.accent : Theme.subtext }
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        // no gap between the icons
                        anchors.margins: -3
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                        property real from: 0
                        property bool moved: false
                        onEntered: win.showHint(app.entry?.name || app.modelData.id, app)
                        onPressed: mouse => { from = win.flat ? mouse.x : mouse.y; moved = false }
                        onPositionChanged: mouse => {
                            if (!pressed || !(pressedButtons & Qt.LeftButton) || !app.modelData.pinned) return
                            const d = (win.flat ? mouse.x : mouse.y) - from
                            if (!moved && Math.abs(d) < 14) return
                            moved = true
                            win.dragId = app.modelData.id
                            const p = mapToItem(row, mouse.x, mouse.y)
                            const at = Math.floor((win.flat ? p.x : p.y) / (win.unit + 6)) - (Config.opt.dockApps ? 1 : 0)
                            win.dropAt = Math.max(0, Math.min(Apps.pins.length - 1, at))
                            if (win.flat) hop.x = d; else hop.y = d
                        }
                        onReleased: {
                            if (!moved) return
                            const id = win.dragId
                            hop.x = hop.y = 0
                            win.dragId = ""
                            Apps.move(id, win.dropAt)
                        }
                        onClicked: mouse => {
                            if (moved) return
                            if (mouse.button === Qt.RightButton) {
                                win.openMenu(app.modelData, app)
                                return
                            }
                            win.menuFor = null
                            if (mouse.button === Qt.MiddleButton) Apps.launch(app.modelData.id)
                            else Apps.click(app.modelData)
                            if (app.modelData.windows.length === 0 || mouse.button === Qt.MiddleButton) bounce.restart()
                        }
                    }
                }
            }
        }
    }

    property int dropAt: 0
    property real menuAt: 0

    function middle(item) {
        const p = item.mapToItem(null, item.width / 2, item.height / 2)
        return flat ? p.x : p.y
    }
    function showHint(text, item) {
        hint = text
        hintAt = middle(item)
    }
    function openMenu(m, item) {
        menuAt = middle(item)
        hint = ""
        menuFor = m
    }

    // name above the icon
    Rectangle {
        visible: win.hint !== "" && win.menuFor === null && win.dragId === "" && over.hovered
        width: name.implicitWidth + 24
        height: 30
        radius: 15
        color: Theme.surface
        border.width: 1
        border.color: Theme.alpha(Theme.accent, 0.3)
        readonly property real off: win.gap + win.thick + (Config.opt.dockZoom ? win.unit * 0.42 : 0) + 8
        x: win.flat ? Math.max(8, Math.min(win.width - width - 8, win.hintAt - width / 2)) : win.side === "left" ? off : win.width - off - width
        y: win.flat ? win.height - off - height : win.hintAt - height / 2
        Behavior on x { enabled: win.flat; NumberAnimation { duration: 90 } }
        Txt { id: name; anchors.centerIn: parent; text: win.hint; size: 13; weight: Font.DemiBold }
    }

    Rectangle {
        id: menu
        visible: win.menuFor !== null
        width: 210
        height: list.implicitHeight + 12
        radius: 18
        color: Theme.surface
        border.width: 1
        border.color: Theme.alpha(Theme.accent, 0.35)
        readonly property real off: win.gap + win.thick + 8
        x: win.flat ? Math.max(8, Math.min(win.width - width - 8, win.menuAt - width / 2)) : win.side === "left" ? off : win.width - off - width
        y: win.flat ? win.height - off - height : Math.max(8, Math.min(win.height - height - 8, win.menuAt - height / 2))
        HoverHandler { id: menuHover; onHoveredChanged: hovered ? hideLater.stop() : hideLater.restart() }
        Column {
            id: list
            x: 6
            y: 6
            width: parent.width - 12
            Repeater {
                model: {
                    const m = win.menuFor
                    if (!m) return []
                    const l = [{ icon: "󰏌", text: m.windows.length > 0 ? Lang.t.dockNew : Lang.t.tileOpen, run: () => Apps.launch(m.id) }]
                    if (DesktopEntries.byId(m.id)) l.push(m.pinned ? { icon: "󰐄", text: Lang.t.dockUnpin, run: () => Apps.unpin(m.id) } : { icon: "󰐃", text: Lang.t.dockPin, run: () => Apps.pin(m.id) })
                    if (m.windows.length > 0) l.push({ icon: "󰅖", text: m.windows.length > 1 ? Lang.t.dockCloseAll : Lang.t.dockClose, run: () => { for (const w of m.windows) w.close() } })
                    l.push({ icon: "󰒓", text: Lang.t.dockSettings, run: () => Actions.openSettings("dock") })
                    return l
                }
                Rectangle {
                    required property var modelData
                    width: list.width
                    height: 36
                    radius: 12
                    color: mh.hovered ? Theme.alpha(Theme.accent, 0.2) : "transparent"
                    Row {
                        x: 12
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 10
                        Icon { anchors.verticalCenter: parent.verticalCenter; text: modelData.icon; size: 16; hoverable: false; color: Theme.accent }
                        Txt { anchors.verticalCenter: parent.verticalCenter; text: modelData.text; size: 13 }
                    }
                    HoverHandler { id: mh }
                    TapHandler { onTapped: { win.menuFor = null; modelData.run() } }
                }
            }
        }
    }
}
