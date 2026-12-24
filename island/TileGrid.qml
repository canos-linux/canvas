import QtQuick
import "../core"
import "../services"
import "../ui"

// tiles: three in a row; in edit mode drag to sort, minus removes, below are the ones you can add
Column {
    id: grid
    property bool edit: false
    property var win
    width: parent ? parent.width : 400
    spacing: 10
    readonly property real cell: (width - 20) / 3

    Item {
        width: parent.width
        height: Math.ceil(Tiles.shown.length / 3) * 74 - 10
        Behavior on height { NumberAnimation { duration: Theme.dur(260); easing.type: Easing.OutCubic } }

        // one delegate per possible tile, so sorting only moves them
        Repeater {
            model: Tiles.all.map(t => t.id)
            Item {
                id: slot
                required property string modelData
                readonly property int at: Tiles.shown.indexOf(modelData)
                readonly property var t: Tiles.all.find(x => x.id === modelData)
                // the place in the grid is animated, not the pixels: a new width moves nothing
                readonly property int spot: at === -1 ? Tiles.shown.length : at
                property real col: spot % 3
                property real row: Math.floor(spot / 3)
                visible: at !== -1
                width: grid.cell
                height: 64
                x: col * (grid.cell + 10)
                y: row * 74
                z: drag.held ? 5 : 1
                scale: drag.held ? 1.06 : 1
                Behavior on col { enabled: grid.edit && !drag.held; NumberAnimation { duration: Theme.dur(260); easing.type: Easing.OutCubic } }
                Behavior on row { enabled: grid.edit && !drag.held; NumberAnimation { duration: Theme.dur(260); easing.type: Easing.OutCubic } }
                Behavior on scale { NumberAnimation { duration: Theme.dur(160) } }

                Tile {
                    anchors.fill: parent
                    icon: slot.t.icon
                    title: slot.t.title
                    sub: slot.t.sub
                    active: slot.t.active
                    onClicked: {
                        const run = slot.t.run
                        if (slot.t.close && grid.win) grid.win.setExpanded(false)
                        run()
                    }
                }
                Rectangle {
                    visible: grid.edit
                    anchors.fill: parent
                    radius: 20
                    color: "transparent"
                    border.width: 1
                    border.color: Theme.alpha(Theme.accent, 0.6)
                }
                MouseArea {
                    id: drag
                    property bool held: false
                    property point from
                    anchors.fill: parent
                    enabled: grid.edit
                    visible: grid.edit
                    cursorShape: held ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                    onPressed: mouse => { from = Qt.point(mouse.x, mouse.y); held = true }
                    onPositionChanged: mouse => {
                        if (!held) return
                        slot.x += mouse.x - from.x
                        slot.y += mouse.y - from.y
                        const c = Math.max(0, Math.min(2, Math.floor((slot.x + slot.width / 2) / (grid.cell + 10))))
                        const r = Math.max(0, Math.floor((slot.y + 32) / 74))
                        const to = Math.min(Tiles.shown.length - 1, r * 3 + c)
                        if (to !== slot.at) Tiles.move(slot.modelData, to)
                    }
                    preventStealing: true
                    // glides from where it was dropped to its place
                    function drop() {
                        if (!held) return
                        slot.col = slot.x / (grid.cell + 10)
                        slot.row = slot.y / 74
                        slot.x = Qt.binding(() => slot.col * (grid.cell + 10))
                        slot.y = Qt.binding(() => slot.row * 74)
                        held = false
                        slot.col = Qt.binding(() => slot.spot % 3)
                        slot.row = Qt.binding(() => Math.floor(slot.spot / 3))
                    }
                    onReleased: drop()
                    onCanceled: drop()
                }
                Rectangle {
                    visible: grid.edit && Tiles.shown.length > 1
                    x: parent.width - 22
                    y: -5
                    width: 22
                    height: 22
                    radius: 11
                    color: Theme.bad
                    Icon { anchors.centerIn: parent; text: "󰍴"; size: 14; hoverable: false; color: Theme.base }
                    MouseArea { anchors.fill: parent; onClicked: Tiles.remove(slot.modelData) }
                }
            }
        }
    }

    Column {
        visible: grid.edit
        width: parent.width
        spacing: 8
        Txt { text: Tiles.shown.length >= 12 ? Lang.t.tilesFull : Lang.t.tilesAdd; size: 12; color: Theme.subtext }
        Flow {
            width: parent.width
            spacing: 6
            Repeater {
                model: Tiles.all.filter(t => Tiles.shown.indexOf(t.id) === -1).map(t => ({ id: t.id, icon: t.icon, title: t.title }))
                Pill { icon: modelData.icon; text: modelData.title; implicitHeight: 30; opacity: Tiles.shown.length >= 12 ? 0.4 : 1; onClicked: Tiles.add(modelData.id) }
            }
        }
    }
}
