import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets

// macOS Cmd+Tab: hold Cmd, tap Tab to walk the apps (most recently used first),
// release Cmd to switch; Shift+Tab walks back. One entry per app, standing for its
// most recently used window. Hyprland binds reach it as global shortcuts
// (quickshell:switcher-next / -prev / -commit), so a press spawns no process.
Scope {
    id: root
    property bool open: false
    property int sel: 0
    property var apps: []

    // Windows on normal workspaces, most recently focused first, one per class.
    function collect() {
        const seen = {}
        return Hyprland.toplevels.values
            .filter(t => t.lastIpcObject?.class !== undefined && (t.lastIpcObject.workspace?.id ?? 1) > 0)
            .sort((a, b) => a.lastIpcObject.focusHistoryID - b.lastIpcObject.focusHistoryID)
            .filter(t => seen[t.lastIpcObject.class] ? false : (seen[t.lastIpcObject.class] = true))
    }
    function step(d) {
        if (!open) {
            apps = collect()
            if (apps.length < 2) return
            sel = 0
            open = true
        }
        sel = (sel + d + apps.length) % apps.length
    }
    function commit() {
        if (!open) return
        open = false
        const a = apps[sel]?.address ?? ""
        if (a) Hyprland.dispatch('hl.dsp.focus({ window = "address:' + (a.startsWith("0x") ? a : "0x" + a) + '" })')
    }

    GlobalShortcut { name: "switcher-next";   onPressed: root.step(1) }
    GlobalShortcut { name: "switcher-prev";   onPressed: root.step(-1) }
    GlobalShortcut { name: "switcher-commit"; onPressed: root.commit() }
    GlobalShortcut { name: "switcher-cancel"; onPressed: root.open = false }   // Esc while Cmd is held

    PanelWindow {
        visible: root.open   // no anchors: the compositor centres it
        implicitWidth: panel.width
        implicitHeight: panel.height
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "kozyrek-switcher"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        Rectangle {
            id: panel
            width: row.width + 24
            height: row.height + name.height + 30
            radius: 22
            color: Theme.bg
            border.width: 1
            border.color: Theme.faint

            Row {
                id: row
                x: 12; y: 12
                spacing: 4
                Repeater {
                    model: root.apps
                    Rectangle {
                        id: cell
                        required property var modelData
                        required property int index
                        readonly property string cls: modelData.lastIpcObject?.class ?? ""
                        readonly property var entry: cls ? DesktopEntries.heuristicLookup(cls) : null
                        readonly property bool hasIcon: (entry?.icon ?? "") !== "" && Quickshell.hasThemeIcon(entry.icon)
                        width: 92; height: 92; radius: 16
                        color: index === root.sel ? Theme.veil(0x38) : "transparent"
                        IconImage {
                            anchors.centerIn: parent
                            implicitSize: 72
                            visible: cell.hasIcon
                            source: cell.hasIcon ? Quickshell.iconPath(cell.entry.icon) : ""
                        }
                        Text {
                            anchors.centerIn: parent
                            visible: !cell.hasIcon
                            text: "\u{F05AF}"; color: Theme.text; font.pixelSize: 48; font.family: Theme.iconFont
                        }
                        MouseArea { anchors.fill: parent; onClicked: { root.sel = cell.index; root.commit() } }
                    }
                }
            }
            Text {
                id: name
                anchors { horizontalCenter: parent.horizontalCenter; top: row.bottom; topMargin: 6 }
                readonly property var t: root.apps[root.sel]
                text: t ? (DesktopEntries.heuristicLookup(t.lastIpcObject?.class ?? "")?.name ?? t.lastIpcObject?.class ?? "") : ""
                color: Theme.text
                font.pixelSize: Theme.fontPx
            }
        }
    }
}
