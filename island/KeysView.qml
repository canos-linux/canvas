import QtQuick
import "../core"
import "../services"
import "../ui"

// overview of all shortcuts (Super + F1)
FocusScope {
    id: kv
    property bool active: false
    onActiveChanged: if (active) { Shortcuts.refresh(); focusTimer.restart() }
    Timer { id: focusTimer; interval: 60; onTriggered: esc.forceActiveFocus() }

    Item {
        id: esc
        focus: true
        Keys.onPressed: event => {
            if (event.key !== Qt.Key_Escape) return
            IslandState.overlay = ""
            event.accepted = true
        }
    }

    readonly property var canvasList: Shortcuts.defs.filter(d => d.group === "canvas" && Shortcuts.keysOf(d) !== "").map(d => ({ name: Shortcuts.name(d), keys: Shortcuts.keysOf(d) }))
    readonly property var otherList: Shortcuts.defs.filter(d => d.group !== "canvas" && Shortcuts.keysOf(d) !== "").map(d => ({ name: Shortcuts.name(d), keys: Shortcuts.keysOf(d) }))
        .concat(Shortcuts.fixed.map(d => ({ name: Shortcuts.name(d), keys: d.keys })), Shortcuts.custom.filter(c => c.keys).map(c => ({ name: c.name, keys: c.keys })))

    Txt {
        id: head
        x: 28
        y: 20
        text: Lang.t.pageShortcuts
        size: 19
        weight: Font.Bold
    }
    Pill {
        anchors.right: parent.right
        anchors.rightMargin: 24
        anchors.verticalCenter: head.verticalCenter
        icon: "󰏫"
        text: Lang.t.scEdit
        onClicked: {
            IslandState.overlay = ""
            IslandState.settingsPage = "shortcuts"
            IslandState.settingsOpen = true
        }
    }

    Row {
        anchors.top: head.bottom
        anchors.topMargin: 16
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: 28
        spacing: 40
        Repeater {
            model: [kv.canvasList, kv.otherList]
            Flickable {
                id: fl
                required property var modelData
                width: (parent.width - 40) / 2
                height: parent.height
                contentHeight: rows.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                Column {
                    id: rows
                    width: parent.width
                    Repeater {
                        model: fl.modelData
                        Item {
                            required property var modelData
                            width: rows.width
                            height: 32
                            Txt { anchors.verticalCenter: parent.verticalCenter; width: parent.width - k.width - 10; text: modelData.name; size: 14; elide: Text.ElideRight }
                            KeyCaps { id: k; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; keys: modelData.keys; size: 11 }
                        }
                    }
                }
            }
        }
    }
}
