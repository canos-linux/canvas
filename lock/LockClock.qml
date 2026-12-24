import QtQuick
import "../core"
import "../ui"

// clock of the lock screen in four styles; unit = pixels for one "size" (also used small in Settings)
Item {
    id: lk
    property string look: "classic"
    property date now: new Date()
    property real unit: 1
    property int align: Text.AlignHCenter
    property color ink: Theme.onWall
    property color tint: Theme.wallAccent
    property bool showDate: true
    implicitWidth: loader.implicitWidth
    implicitHeight: loader.implicitHeight

    readonly property string hh: Qt.formatTime(now, Config.opt.clock24 ? "HH" : "h AP").replace(/\s*[AP]M$/i, "")
    readonly property string mm: Qt.formatTime(now, "mm")
    readonly property string day: now.toLocaleString(Lang.locale, Lang.t.dateLong)

    function px(v) { return Math.max(1, Math.round(v * lk.unit)) }

    Loader {
        id: loader
        sourceComponent: lk.look === "big" ? big : lk.look === "stacked" ? stacked : lk.look === "analog" ? analog : classic
    }

    component Day: Txt {
        visible: lk.showDate
        width: Math.max(implicitWidth, parent ? parent.width : 0)
        horizontalAlignment: lk.align
        text: lk.day
        size: lk.px(22)
        color: Theme.alpha(lk.ink, 0.8)
    }

    Component {
        id: classic
        Column {
            spacing: lk.px(4)
            Txt { width: Math.max(implicitWidth, parent.width); horizontalAlignment: lk.align; text: Qt.formatTime(lk.now, Config.timeFmt); size: lk.px(128); weight: Font.Bold; color: lk.ink }
            Day {}
        }
    }
    Component {
        id: big
        Column {
            spacing: -lk.px(18)
            Day { size: lk.px(26); weight: Font.DemiBold; color: lk.tint }
            Txt { width: Math.max(implicitWidth, parent.width); horizontalAlignment: lk.align; text: lk.hh + ":" + lk.mm; size: lk.px(250); weight: Font.Black; color: lk.ink }
        }
    }
    Component {
        id: stacked
        Column {
            spacing: -lk.px(56)
            Txt { width: Math.max(implicitWidth, parent.width); horizontalAlignment: lk.align; text: lk.hh; size: lk.px(200); weight: Font.Black; color: lk.ink }
            Txt { width: Math.max(implicitWidth, parent.width); horizontalAlignment: lk.align; text: lk.mm; size: lk.px(200); weight: Font.Black; color: lk.tint }
            Item { width: 1; height: lk.px(68); visible: lk.showDate }
            Day {}
        }
    }
    Component {
        id: analog
        Column {
            spacing: lk.px(20)
            Item {
                width: Math.max(lk.px(270), parent.width)
                height: lk.px(270)
                Rectangle {
                    id: face
                    x: lk.align === Text.AlignLeft ? 0 : lk.align === Text.AlignRight ? parent.width - width : (parent.width - width) / 2
                    width: lk.px(270)
                    height: width
                    radius: width / 2
                    color: Theme.alpha(Theme.night, 0.45)
                    border.width: lk.px(2)
                    border.color: Theme.alpha(lk.tint, 0.5)
                    Repeater {
                        model: 12
                        Item {
                            anchors.centerIn: parent
                            height: face.height
                            width: 1
                            rotation: index * 30
                            Rectangle {
                                anchors.horizontalCenter: parent.horizontalCenter
                                y: lk.px(14)
                                width: lk.px(index % 3 === 0 ? 5 : 3)
                                height: lk.px(index % 3 === 0 ? 18 : 9)
                                radius: width / 2
                                color: Theme.alpha(lk.ink, index % 3 === 0 ? 0.9 : 0.45)
                            }
                        }
                    }
                    component Hand: Item {
                        id: hand
                        property real len: 60
                        property real thick: 8
                        property color ink: lk.ink
                        anchors.centerIn: parent
                        width: 1
                        height: 1
                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: -hand.len
                            width: hand.thick
                            height: hand.len + hand.thick
                            radius: width / 2
                            color: hand.ink
                        }
                    }
                    Hand { len: lk.px(66); thick: lk.px(11); rotation: (lk.now.getHours() % 12) * 30 + lk.now.getMinutes() / 2 }
                    Hand { len: lk.px(100); thick: lk.px(7); ink: lk.tint; rotation: lk.now.getMinutes() * 6 }
                    Rectangle { anchors.centerIn: parent; width: lk.px(16); height: width; radius: width / 2; color: lk.ink }
                }
            }
            Day {}
        }
    }
}
