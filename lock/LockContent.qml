import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Pam
import "../core"
import "../services"
import "../ui"

Item {
    id: lc
    property bool preview: false
    property string status: ""
    property int lockedMin: 0     // pam_faillock: minutes until the next try counts
    readonly property bool bad: status === "wrong" || status === "locked"
    signal unlocked()

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    Image {
        id: bg
        anchors.fill: parent
        source: CurrentTheme.dir !== "" ? "file://" + CurrentTheme.dir + "/lock.png" : ""
        fillMode: Image.PreserveAspectCrop
        visible: false
    }

    MultiEffect {
        anchors.fill: parent
        source: bg
        blurEnabled: true
        blur: 1.0 - lc.leave
        blurMax: 64
        brightness: -0.15 * (1 - lc.leave)
        scale: intro.running ? 1.08 : 1
        Behavior on scale { NumberAnimation { duration: 900; easing.type: Easing.OutCubic } }
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.alpha(Theme.night, 0.35 * (1 - lc.leave))
    }

    // unlocked: blur and clock go away, then the desktop with the same picture is there
    property real leave: 0
    readonly property real u: Math.max(0.55, Math.min(1.7, height / 1080)) * Config.opt.lockClockSize
    SequentialAnimation {
        id: outro
        NumberAnimation { target: lc; property: "leave"; to: 1; duration: Theme.dur(420); easing.type: Easing.InOutCubic }
        ScriptAction { script: lc.unlocked() }
    }

    Item {
        id: clockCol
        readonly property string pos: Config.opt.lockClockPos
        x: pos === "left" ? parent.width * 0.08 : pos === "right" ? parent.width * 0.92 - width : (parent.width - width) / 2
        y: pos === "center" ? Math.max(parent.height * 0.06, parent.height * 0.36 - height / 2) : (parent.height - height) / 2
        width: face.implicitWidth
        height: face.implicitHeight
        property real fadeIn: 0
        opacity: fadeIn * (1 - lc.leave)
        transform: [Translate { id: clockShift; y: -60 }, Translate { y: -80 * lc.leave }]
        LockClock {
            id: face
            look: Config.opt.lockClock
            now: clock.date
            unit: lc.u
            align: clockCol.pos === "left" ? Text.AlignLeft : clockCol.pos === "right" ? Text.AlignRight : Text.AlignHCenter
        }
    }

    Rectangle {
        id: pill
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.horizontalCenterOffset: 0
        y: parent.height * 0.62
        width: input.text.length > 0 ? Math.max(260, 120 + input.text.length * 22) : lc.status === "locked" ? 420 : 260
        height: 64
        radius: 32
        color: Theme.panel
        border.width: 2
        border.color: lc.bad ? Theme.bad : Theme.alpha(Theme.accent, lc.status === "checking" ? 1 : 0.6)
        property real fadeIn: 0
        opacity: fadeIn * (1 - lc.leave)
        Behavior on width { NumberAnimation { duration: Theme.dur(300); easing.type: Easing.OutBack } }
        Behavior on border.color { ColorAnimation { duration: 200 } }

        ClippingRectangle {
            id: avatar
            anchors.left: parent.left
            anchors.leftMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            width: 48
            height: 48
            radius: 24
            color: Theme.surfaceHigh
            Image {
                anchors.fill: parent
                source: CurrentTheme.face !== "" ? "file://" + CurrentTheme.face : ""
                fillMode: Image.PreserveAspectCrop
            }
        }

        Txt {
            visible: input.text.length === 0
            anchors.left: avatar.right
            anchors.leftMargin: 16
            anchors.verticalCenter: parent.verticalCenter
            text: lc.status === "locked" ? Lang.t.pwLocked.arg(lc.lockedMin) : lc.status === "wrong" ? Lang.t.pwWrong : Lang.t.pwEnter
            size: 16
            color: lc.bad ? Theme.bad : Theme.subtext
        }

        Row {
            anchors.left: avatar.right
            anchors.leftMargin: 18
            anchors.verticalCenter: parent.verticalCenter
            spacing: 10
            Repeater {
                model: input.text.length
                Rectangle {
                    width: 12
                    height: 12
                    radius: 6
                    color: Theme.accent
                    scale: 0
                    Component.onCompleted: pop.start()
                    NumberAnimation on scale {
                        id: pop
                        running: false
                        to: 1
                        duration: Theme.dur(220)
                        easing.type: Easing.OutBack
                    }
                    SequentialAnimation on opacity {
                        running: lc.status === "checking"
                        loops: Animation.Infinite
                        NumberAnimation { to: 0.3; duration: 400 }
                        NumberAnimation { to: 1; duration: 400 }
                    }
                }
            }
        }

        SequentialAnimation {
            id: shake
            NumberAnimation { target: pill; property: "anchors.horizontalCenterOffset"; to: -18; duration: 50 }
            NumberAnimation { target: pill; property: "anchors.horizontalCenterOffset"; to: 18; duration: 80 }
            NumberAnimation { target: pill; property: "anchors.horizontalCenterOffset"; to: -10; duration: 80 }
            NumberAnimation { target: pill; property: "anchors.horizontalCenterOffset"; to: 0; duration: 70 }
        }
    }

    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 40
        spacing: 24
        opacity: 0.85 * (1 - lc.leave)

        Row {
            visible: Power.present
            spacing: 8
            BatteryIcon { anchors.verticalCenter: parent.verticalCenter }
            Txt { anchors.verticalCenter: parent.verticalCenter; text: Power.percent + "%"; size: 14; color: Theme.onWall }
        }
        Txt {
            visible: Media.player !== null && Media.title !== "" && !Config.opt.lockMusic
            anchors.verticalCenter: parent.verticalCenter
            text: "󰎈  " + Media.title
            size: 14
            color: Theme.onWall
        }
        Txt {
            visible: lc.preview
            anchors.verticalCenter: parent.verticalCenter
            text: Lang.t.lockPreviewHint
            size: 14
            color: Theme.alpha(Theme.onWall, 0.7)
        }
    }

    LockExtras {
        anchors.fill: parent
        z: 10
        opacity: clockCol.opacity
    }

    ParallelAnimation {
        id: intro
        running: true
        NumberAnimation { target: clockCol; property: "fadeIn"; to: 1; duration: Theme.dur(700) }
        NumberAnimation { target: clockShift; property: "y"; to: 0; duration: Theme.dur(800); easing.type: Easing.OutCubic }
        SequentialAnimation {
            PauseAnimation { duration: Theme.dur(250) }
            NumberAnimation { target: pill; property: "fadeIn"; to: 1; duration: Theme.dur(500) }
        }
    }

    PamContext {
        id: pam
        onPamMessage: {
            // "(10 minutes left to unlock)" / "(noch 10 Minuten …)"
            const m = !responseRequired && message.match(/(\d+)\s*min/i)
            if (m) lc.lockedMin = parseInt(m[1])
            if (responseRequired) respond(input.text)
        }
        onCompleted: result => {
            if (result === PamResult.Success) {
                lc.status = ""
                outro.restart()
            } else {
                lc.status = lc.lockedMin > 0 ? "locked" : "wrong"
                input.text = ""
                shake.restart()
            }
        }
    }

    TextInput {
        id: input
        width: 1
        height: 1
        opacity: 0
        focus: true
        echoMode: TextInput.Password
        Component.onCompleted: forceActiveFocus()
        onTextChanged: if (text.length > 0 && lc.bad) lc.status = ""
        Keys.onPressed: event => {
            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                if (text.length > 0 && lc.status !== "checking" && !outro.running) {
                    lc.status = "checking"
                    lc.lockedMin = 0
                    if (!pam.start()) lc.status = "wrong"
                }
                event.accepted = true
            } else if (event.key === Qt.Key_Escape) {
                if (lc.preview) outro.restart()
                else text = ""
                event.accepted = true
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        onClicked: input.forceActiveFocus()
    }
    MouseArea {
        anchors.fill: pill
        z: 11
        cursorShape: Qt.IBeamCursor
        onClicked: input.forceActiveFocus()
    }
}
