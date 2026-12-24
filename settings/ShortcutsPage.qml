import QtQuick
import Quickshell
import Quickshell.Wayland
import "../core"
import "../services"
import "../ui"

Column {
    id: page
    width: parent ? parent.width : 400
    property string recording: ""   // id of the entry that waits for keys
    property string message: ""
    property string messageFor: ""

    onVisibleChanged: {
        stop()
        if (visible) Shortcuts.refresh()
    }

    function record(id) {
        message = ""
        recording = id
        catcher.forceActiveFocus()
    }
    function stop() { recording = "" }
    function say(id, text) {
        messageFor = id
        message = text
    }

    // Super and all shortcuts reach this window while keys are recorded
    ShortcutInhibitor {
        window: page.QsWindow.window
        enabled: page.recording !== ""
    }

    Item {
        id: catcher
        width: 0
        height: 0
        onActiveFocusChanged: if (!activeFocus) page.stop()
        Keys.onPressed: event => {
            if (page.recording === "") return
            event.accepted = true
            if (event.key === Qt.Key_Escape && event.modifiers === Qt.NoModifier) return page.stop()
            const k = Shortcuts.fromEvent(event)
            if (k === "") return
            if (k === null) return page.say(page.recording, Lang.t.scBad)
            const id = page.recording
            const other = Shortcuts.usedBy(k, id)
            if (other !== "") return page.say(id, Lang.t.scUsed.arg(Shortcuts.parts(k).join(" + ")).arg(other))
            page.message = ""
            page.stop()
            Shortcuts.setKeys(id, k)
        }
    }

    component Entry: Column {
        id: en
        property string key: ""
        property string title: ""
        property string sub: ""
        property string keys: ""
        property bool changed: false
        property bool removable: false
        signal removed()
        readonly property bool rec: page.recording === key
        width: page.width
        Item {
            width: parent.width
            height: 48
            Column {
                anchors.verticalCenter: parent.verticalCenter
                Txt { text: en.title; size: 15; weight: Font.Medium }
                Txt { visible: text !== ""; text: en.sub; size: 12; color: Theme.subtext }
            }
            Row {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 10
                Icon {
                    visible: en.changed && !en.rec
                    anchors.verticalCenter: parent.verticalCenter
                    text: "󰕌"
                    size: 17
                    color: Theme.subtext
                    onClicked: {
                        const def = Shortcuts.defs.find(d => d.id === en.key)
                        const other = def.keys === "" ? "" : Shortcuts.usedBy(def.keys, en.key)
                        if (other !== "") return page.say(en.key, Lang.t.scUsed.arg(Shortcuts.parts(def.keys).join(" + ")).arg(other))
                        page.message = ""
                        Shortcuts.reset(en.key)
                    }
                }
                Rectangle {
                    width: Math.max(120, (en.rec ? hint.implicitWidth : caps.implicitWidth) + 24)
                    height: 34
                    radius: 12
                    color: en.rec ? Theme.alpha(Theme.accent, 0.25) : area.containsMouse ? Theme.surfaceHigh : Theme.surface
                    border.width: en.rec ? 1 : 0
                    border.color: Theme.accent
                    Behavior on color { ColorAnimation { duration: Theme.dur(150) } }
                    KeyCaps { id: caps; anchors.centerIn: parent; visible: !en.rec; keys: en.keys }
                    Txt {
                        id: hint
                        anchors.centerIn: parent
                        visible: en.rec || en.keys === ""
                        text: en.rec ? Lang.t.scPress : Lang.t.scNone
                        size: 13
                        color: en.rec ? Theme.accent : Theme.subtext
                    }
                    MouseArea {
                        id: area
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: en.rec ? page.stop() : page.record(en.key)
                    }
                }
                Icon {
                    visible: !en.rec && (en.keys !== "" || en.removable)
                    anchors.verticalCenter: parent.verticalCenter
                    text: "󰅖"
                    size: 15
                    color: Theme.subtext
                    onClicked: en.removable ? en.removed() : Shortcuts.setKeys(en.key, "")
                }
            }
        }
        Txt {
            visible: page.message !== "" && page.messageFor === en.key
            width: parent.width
            horizontalAlignment: Text.AlignRight
            text: page.message
            size: 12
            color: "#ff7a7a"
            bottomPadding: 6
            wrapMode: Text.WordWrap
        }
        Rectangle { width: parent.width; height: 1; color: Theme.alpha(Theme.text, 0.06) }
    }

    Row {
        width: parent.width
        bottomPadding: 6
        Txt {
            width: parent.width - reset.width - 12
            anchors.verticalCenter: parent.verticalCenter
            text: Lang.t.scAbout
            size: 13
            color: Theme.subtext
            wrapMode: Text.WordWrap
        }
        PillButton {
            id: reset
            text: Lang.t.scResetAll
            enabled: Object.keys(Shortcuts.changed).length > 0
            onClicked: Shortcuts.resetAll()
        }
    }

    Repeater {
        model: Shortcuts.groups
        Column {
            id: grp
            required property string modelData
            width: page.width
            Txt { text: Lang.t["scg_" + grp.modelData]; size: 13; weight: Font.DemiBold; color: Theme.accent; topPadding: 14 }
            Repeater {
                model: Shortcuts.defs.filter(d => d.group === grp.modelData)
                Entry {
                    required property var modelData
                    key: modelData.id
                    title: Shortcuts.name(modelData)
                    keys: Shortcuts.keysOf(modelData)
                    changed: Shortcuts.isChanged(modelData)
                }
            }
        }
    }

    Txt { text: Lang.t.scg_custom; size: 13; weight: Font.DemiBold; color: Theme.accent; topPadding: 18 }
    Repeater {
        model: Shortcuts.custom
        Entry {
            required property var modelData
            required property int index
            key: "c" + index
            title: modelData.name
            sub: modelData.cmd !== modelData.name ? modelData.cmd : ""
            keys: modelData.keys || ""
            removable: true
            onRemoved: Shortcuts.removeCustom(index)
        }
    }
    Row {
        width: parent.width
        topPadding: 10
        spacing: 8
        Field { id: cName; width: (parent.width - add.width - 16) * 0.4; placeholder: Lang.t.scCustomName }
        Field { id: cCmd; width: (parent.width - add.width - 16) * 0.6; placeholder: Lang.t.scCustomCmd; onAccepted: add.clicked() }
        PillButton {
            id: add
            text: Lang.t.scAdd
            enabled: cCmd.text.trim() !== ""
            onClicked: {
                if (cCmd.text.trim() === "") return
                Shortcuts.addCustom(cName.text.trim(), cCmd.text.trim())
                cName.text = ""
                cCmd.text = ""
                Qt.callLater(() => page.record("c" + (Shortcuts.custom.length - 1)))
            }
        }
    }
}
