import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import "../" as K
import "../lib/parse.js" as Parse

// Default sink: icon + percent. Click opens output and microphone, right click
// toggles mute, scroll steps by 5 %. Same 0..150 % range as the OSD. A microphone
// sign joins while the default source is muted or in use, amber when nobody would hear it.
K.Pill {
    id: root
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var audio: sink?.audio ?? null
    readonly property bool muted: audio?.muted ?? false
    readonly property real vol: audio?.volume ?? 0
    readonly property var source: Pipewire.defaultAudioSource
    readonly property var mic: source?.audio ?? null
    readonly property bool micMuted: mic?.muted ?? false
    readonly property bool micLow: (mic?.volume ?? 1) < 0.45
    readonly property bool micUsed: links.linkGroups.length > 0   // level meters, ours included, are not listed
    readonly property var devices: Pipewire.nodes.values.filter(n => n.audio && !n.isStream)
    visible: audio !== null
    active: menu.open

    PwObjectTracker { objects: [root.sink, root.source] }
    PwNodeLinkTracker { id: links; node: root.source }

    function icon() { return muted ? "\u{F0581}" : vol < 0.34 ? "\u{F057F}" : vol < 0.67 ? "\u{F0580}" : "\u{F057E}" }
    function micIcon() { return micMuted ? "\u{F036D}" : "\u{F036C}" }

    onClicked: button => { if (button !== Qt.RightButton) menu.open = !menu.open; else if (audio) audio.muted = !audio.muted }
    onWheeled: delta => { if (audio) audio.volume = Parse.stepVolume(audio.volume, delta > 0 ? "+5" : "-5", 1.5) }

    Text { visible: root.micMuted || root.micUsed; text: root.micIcon(); color: root.micMuted || root.micLow ? K.Theme.warn : K.Theme.text; font.pixelSize: 16; font.family: K.Theme.iconFont; anchors.verticalCenter: parent.verticalCenter }
    Text { text: root.icon(); color: root.muted ? K.Theme.dim : K.Theme.text; font.pixelSize: 16; font.family: K.Theme.iconFont; anchors.verticalCenter: parent.verticalCenter }
    Text { text: Math.round(root.vol * 100) + "%"; color: root.muted ? K.Theme.dim : K.Theme.text; font.pixelSize: K.Theme.fontPx; anchors.verticalCenter: parent.verticalCenter }

    K.Popup {
        id: menu
        pill: root
        contentWidth: 300

        VolumePart {
            title: "Sound"; glyph: root.icon(); max: 1.5; warn: root.vol > 1
            node: root.sink; devices: root.devices.filter(n => n.isSink)
            onPicked: device => Pipewire.preferredDefaultAudioSink = device
        }
        Rectangle { visible: micPart.visible; width: parent.width; height: 1; color: K.Theme.faint }
        VolumePart {
            id: micPart
            title: "Microphone"; glyph: root.micIcon(); max: 1; warn: root.micLow
            node: root.source; devices: root.devices.filter(n => !n.isSink)
            onPicked: device => Pipewire.preferredDefaultAudioSource = device
        }
        // Opens the microphone, so only while the popup is on screen. A sound card's level is
        // read after its volume (what others get), a virtual source's before it.
        PwNodePeakMonitor { id: level; node: root.source; enabled: menu.visible }
        Row {
            visible: micPart.visible
            spacing: 8
            Text { id: levelLabel; text: "Input level"; color: K.Theme.dim; font.pixelSize: 12 }
            Rectangle {
                width: micPart.width - levelLabel.width - 8; height: 6; radius: 3
                color: K.Theme.faint
                anchors.verticalCenter: parent.verticalCenter
                Rectangle {
                    width: parent.width * Math.min(1, level.peak)
                    height: parent.height; radius: 3
                    color: K.Theme.good
                    Behavior on width { NumberAnimation { duration: 80 } }
                }
            }
        }
    }
}
