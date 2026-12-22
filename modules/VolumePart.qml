import QtQuick
import QtQuick.Controls
import "../" as K

// One half of the sound popup, output or microphone: mute switch, device list, slider.
// A file of its own, not an inline component of Volume.qml: a running bar cannot
// hot-reload a file that gains one ("Part is not a type").
Column {
    id: part
    required property string title
    required property string glyph
    required property var node          // the default device
    required property var devices
    required property real max
    required property bool warn
    readonly property var audio: node?.audio ?? null
    readonly property bool muted: audio?.muted ?? false
    readonly property real vol: audio?.volume ?? 0
    signal picked(var device)
    visible: audio !== null
    width: parent.width
    spacing: 10

    Row {
        Text { text: part.title; color: K.Theme.text; font.pixelSize: 15; font.bold: true; anchors.verticalCenter: parent.verticalCenter; width: part.width - 60 }
        Switch { checked: !part.muted; onToggled: part.audio.muted = !checked }
    }
    // Click one to make it the default (streams follow via WirePlumber).
    Repeater {
        model: part.devices
        Rectangle {
            required property var modelData
            readonly property bool current: modelData === part.node
            width: part.width; height: 28; radius: 8
            color: ma.containsMouse ? K.Theme.veil(0x33) : "transparent"
            Text {
                anchors { left: parent.left; leftMargin: 8; right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                text: (parent.current ? "✓  " : "    ") + (modelData.description || modelData.nickname || modelData.name)
                color: parent.current ? K.Theme.accent : K.Theme.dim
                font.pixelSize: 12; elide: Text.ElideRight
            }
            MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; onClicked: part.picked(modelData) }
        }
    }
    Row {
        spacing: 8
        Text {
            text: part.glyph; color: part.muted ? K.Theme.dim : K.Theme.text; font.pixelSize: 18; font.family: K.Theme.iconFont
            width: 20                      // the glyphs differ in width, the two sliders line up
            anchors.verticalCenter: parent.verticalCenter
            MouseArea { anchors.fill: parent; onClicked: part.audio.muted = !part.muted }
        }
        Slider {
            from: 0; to: part.max; stepSize: 0.01
            value: part.vol
            onMoved: if (part.audio) part.audio.volume = value
            width: part.width - 80
            anchors.verticalCenter: parent.verticalCenter
        }
        Text { text: Math.round(part.vol * 100) + "%"; color: part.warn ? K.Theme.warn : K.Theme.text; font.pixelSize: K.Theme.fontPx; font.bold: true; width: 40; horizontalAlignment: Text.AlignRight; anchors.verticalCenter: parent.verticalCenter }
    }
}
