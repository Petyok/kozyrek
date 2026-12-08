pragma Singleton
import QtQuick

QtObject {
    // Translucent like macOS panels; Hyprland blurs what is behind (layer rules on kozyrek-*)
    readonly property color bg:     "#bf141826"
    readonly property color accent: "#b69ad6"
    readonly property color text:   "#eef1fa"
    readonly property color dim:    "#a6b6c4d8"
    readonly property color faint:  "#33ffffff"
    readonly property color today:  "#705492"
    readonly property color warn:   "#e8b34a"
    readonly property color good:   "#4ade80"
    readonly property color bad:    "#e05561"

    // macOS-style menu bar: one thin translucent strip, flat items on it
    readonly property color barBg: "#a6101420"
    readonly property int barH:   30
    readonly property int pillH:  24
    readonly property int pad:    8
    readonly property int radius: 12
    readonly property int pillRadius: 6
    readonly property int fontPx: 13
    readonly property string iconFont: "Symbols Nerd Font"
}
