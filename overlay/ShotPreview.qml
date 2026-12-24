import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import "../core"
import "../services"
import "../ui"

// new screenshot: small picture in the corner for a few seconds
LazyLoader {
    active: Shots.preview

    PanelWindow {
        id: win
        screen: Quickshell.screens.find(s => s.name === Hypr.focusedMonitor) || Quickshell.screens[0]
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "canvas-toasts"
        anchors { bottom: true; right: true }
        implicitWidth: 340
        implicitHeight: 320
        mask: Region { item: card }
        property bool going: false

        Timer {
            interval: 6000
            running: !hov.hovered && !win.going
            onTriggered: win.going = true
        }

        Rectangle {
            id: card
            width: 300
            height: 236
            y: parent.height - height - 24
            property real out: 1
            x: parent.width - (width + 24) * (1 - out)
            Component.onCompleted: out = 0
            states: State { when: win.going; PropertyChanges { card.out: 1 } }
            Behavior on out { NumberAnimation { duration: Theme.dur(420); easing.type: win.going ? Easing.InCubic : Theme.spring; easing.overshoot: 1 } }
            onOutChanged: if (win.going && out === 1) Shots.preview = false
            radius: 22
            color: Theme.panel
            border.width: 1
            border.color: Theme.alpha(Theme.accent, 0.4)
            HoverHandler { id: hov }

            ClippingRectangle {
                x: 10
                y: 10
                width: parent.width - 20
                height: 170
                radius: 14
                color: Theme.surface
                Image {
                    anchors.fill: parent
                    source: Shots.last !== "" ? "file://" + Shots.last : ""
                    fillMode: Image.PreserveAspectFit
                    sourceSize.width: 560
                    asynchronous: true
                }
                TapHandler { onTapped: Shots.edit(Shots.last) }
            }
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 190
                spacing: 8
                Pill { icon: "󰏫"; text: Lang.t.shotEdit; primary: true; onClicked: Shots.edit(Shots.last) }
                Pill { icon: "󰊄"; text: Lang.t.shotText; onClicked: { win.going = true; Shots.read("", Shots.last) } }
                Pill { icon: "󰩹"; onClicked: Shots.trash(Shots.last) }
                Pill { icon: "󰅖"; onClicked: win.going = true }
            }
        }
    }
}
