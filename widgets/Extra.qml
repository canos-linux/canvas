import QtQuick
import Quickshell
import Quickshell.Io
import "../core"
import "../services"
import "../ui"

// content of the newer widgets: notes, to-do, countdown, batteries
Item {
    id: ex
    property string kind: ""
    property date today: new Date()
    implicitHeight: loader.item ? loader.item.implicitHeight : 0
    Loader {
        id: loader
        width: parent.width
        active: ex.visible
        sourceComponent: ex.kind === "notes" ? notes : ex.kind === "todo" ? todo : ex.kind === "count" ? count : battery
    }

    component Head: Txt { size: 13; weight: Font.DemiBold; color: Theme.accent }

    Component {
        id: notes
        Column {
            spacing: 8
            Head { text: Lang.t.wNotes }
            Flickable {
                id: flick
                width: parent.width
                height: Math.max(80, Math.min(260, edit.implicitHeight))
                contentHeight: edit.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                TextEdit {
                    id: edit
                    HoverHandler { cursorShape: Qt.IBeamCursor }
                    width: flick.width
                    height: Math.max(implicitHeight, 80)
                    color: Theme.text
                    selectionColor: Theme.alpha(Theme.accent, 0.4)
                    font.family: Theme.font
                    font.pixelSize: 14
                    wrapMode: TextEdit.Wrap
                    text: Config.opt.noteText
                    onTextChanged: if (activeFocus) save.restart()
                    Keys.onEscapePressed: focus = false
                    onCursorRectangleChanged: {
                        const c = cursorRectangle
                        if (c.y < flick.contentY) flick.contentY = c.y
                        else if (c.y + c.height > flick.contentY + flick.height) flick.contentY = c.y + c.height - flick.height
                    }
                    Timer { id: save; interval: 700; onTriggered: Config.opt.noteText = edit.text }
                    Txt { visible: edit.text === ""; text: Lang.t.wNotesHint; color: Theme.alpha(Theme.subtext, 0.7) }
                }
            }
        }
    }

    Component {
        id: todo
        Column {
            id: td
            spacing: 6
            readonly property var list: { try { return JSON.parse(Config.opt.todos) || [] } catch (e) { return [] } }
            function put(l) { Config.opt.todos = JSON.stringify(l) }
            Item {
                width: parent.width
                height: 20
                Head { text: Lang.t.wTodo }
                Txt { anchors.right: parent.right; visible: td.list.length > 0; text: td.list.filter(t => t.done).length + " / " + td.list.length; size: 12; color: Theme.subtext }
            }
            Repeater {
                model: td.list.slice(0, 8)
                Item {
                    id: line
                    required property var modelData
                    required property int index
                    width: td.width
                    height: 30
                    HoverHandler { id: lh }
                    Rectangle {
                        id: box
                        anchors.verticalCenter: parent.verticalCenter
                        width: 20
                        height: 20
                        radius: 7
                        color: line.modelData.done ? Theme.accent : "transparent"
                        border.width: 2
                        border.color: line.modelData.done ? Theme.accent : Theme.subtext
                        Icon { anchors.centerIn: parent; visible: line.modelData.done; text: "󰄬"; size: 14; hoverable: false; color: Theme.base }
                    }
                    Txt {
                        anchors.left: box.right
                        anchors.leftMargin: 12
                        anchors.right: del.left
                        anchors.verticalCenter: parent.verticalCenter
                        text: line.modelData.text
                        font.strikeout: line.modelData.done
                        color: line.modelData.done ? Theme.subtext : Theme.text
                        elide: Text.ElideRight
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: td.put(td.list.map((t, i) => i === line.index ? { text: t.text, done: !t.done } : t))
                    }
                    Icon { id: del; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; opacity: lh.hovered ? 1 : 0; text: "󰅖"; size: 14; color: Theme.subtext; onClicked: td.put(td.list.filter((t, i) => i !== line.index)) }
                }
            }
            Field {
                visible: td.list.length < 8
                width: parent.width
                implicitHeight: 34
                placeholder: Lang.t.wTodoHint
                input.Keys.onEscapePressed: input.focus = false
                onAccepted: {
                    const v = text.trim()
                    if (v === "") return
                    td.put(td.list.concat([{ text: v, done: false }]))
                    text = ""
                }
            }
        }
    }

    Component {
        id: count
        Row {
            id: cd
            readonly property var d: Config.opt.countDate.split("-").map(Number)
            readonly property int days: d.length === 3 ? Math.round((new Date(d[0], d[1] - 1, d[2]) - new Date(ex.today.getFullYear(), ex.today.getMonth(), ex.today.getDate())) / 86400000) : 0
            spacing: 18
            Txt { anchors.verticalCenter: parent.verticalCenter; text: Config.opt.countDate === "" ? "󰃭" : Math.abs(cd.days); font.family: Config.opt.countDate === "" ? Theme.iconFont : Theme.font; size: 46; weight: Font.Black; color: Theme.accent }
            Column {
                anchors.verticalCenter: parent.verticalCenter
                width: ex.width - 130
                Txt { width: parent.width; text: Config.opt.countName || Lang.t.wCount; size: 16; weight: Font.Bold; elide: Text.ElideRight }
                Txt { width: parent.width; text: Config.opt.countDate === "" ? Lang.t.wCountSet : cd.days === 0 ? Lang.t.wCountToday : cd.days > 0 ? Lang.t.wCountLeft : Lang.t.wCountAgo; size: 13; color: Theme.subtext; wrapMode: Text.WordWrap }
            }
        }
    }

    Component {
        id: battery
        Flow {
            spacing: 22
            Repeater {
                model: Batteries.list
                Ring { value: modelData.v; label: modelData.name; text: Math.round(modelData.v * 100) + "%"; tint: modelData.v < 0.2 && !modelData.charging ? Theme.bad : Theme.accent }
            }
            Txt { visible: Batteries.list.length === 0; text: Lang.t.wBatteryNone; size: 13; color: Theme.subtext }
        }
    }
}
