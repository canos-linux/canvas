import QtQuick
import "../core"
import "../services"

// a shortcut as small key caps
Row {
    id: caps
    property string keys: ""
    property int size: 12
    spacing: 4
    Repeater {
        model: caps.keys === "" ? [] : Shortcuts.parts(caps.keys)
        Rectangle {
            required property string modelData
            width: Math.max(height, cap.implicitWidth + 14)
            height: caps.size + 12
            radius: 7
            color: Theme.surfaceHigh
            border.width: 1
            border.color: Theme.alpha(Theme.text, 0.12)
            Txt {
                id: cap
                anchors.centerIn: parent
                text: parent.modelData
                size: caps.size
                weight: Font.Medium
            }
        }
    }
}
