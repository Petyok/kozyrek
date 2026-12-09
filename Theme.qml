pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: root

    // Light or dark follows the desktop: ~/.local/bin/appearance writes the mode here
    // (light by day, dark at night). No file, or anything but "light", means dark.
    property bool dark: true
    property FileView _mode: FileView {
        path: Quickshell.env("HOME") + "/.local/state/appearance/mode"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: { const m = text().trim(); if (m) root.dark = m !== "light" }
    }

    // Translucent like macOS panels; Hyprland blurs what is behind (layer rules on kozyrek-*)
    readonly property color bg:     dark ? "#bf141826" : "#bff5f5f7"
    readonly property color accent: dark ? "#b69ad6" : "#9a6fd0"   // text on panels and a fill under text
    readonly property color text:   dark ? "#eef1fa" : "#1d1d1f"
    readonly property color dim:    dark ? "#a6b6c4d8" : "#993c3c43"
    readonly property color faint:  dark ? "#33ffffff" : "#24000000"
    readonly property color today:  dark ? "#705492" : "#d9c6f2"
    readonly property color warn:   dark ? "#e8b34a" : "#b07a00"
    readonly property color good:   dark ? "#4ade80" : "#1a9e4b"
    readonly property color bad:    dark ? "#e05561" : "#d13a48"

    // Hover and pressed tints: a wash of the text colour over the panel. `a` is the
    // 0-255 alpha tuned for dark; on light panels black needs about half of it.
    function veil(a) { return dark ? Qt.rgba(1, 1, 1, a / 255) : Qt.rgba(0, 0, 0, a / 255 * 0.55) }

    // macOS-style menu bar: one thin translucent strip, flat items on it
    readonly property color barBg: dark ? "#a6101420" : "#a6f2f2f7"
    readonly property int barH:   30
    readonly property int pillH:  24
    readonly property int pad:    8
    readonly property int radius: 12
    readonly property int pillRadius: 6
    readonly property int fontPx: 13
    readonly property string iconFont: "Symbols Nerd Font"
}
