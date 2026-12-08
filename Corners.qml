import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

// macOS hot corners on the bottom edge (the top corners belong to the bar):
// bottom left opens Mission Control, bottom right shows the desktop (an empty
// workspace; again goes back). The pointer must rest in the corner for a moment,
// and nothing fires while a real fullscreen window (a game) is up.
Scope {
    id: root
    required property var overview

    component Corner: PanelWindow {
        id: c
        property bool leftSide
        signal fire()
        visible: !Kozy.fsActive
        anchors { bottom: true; left: leftSide; right: !leftSide }
        implicitWidth: 2
        implicitHeight: 2
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "kozyrek-corner"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            onContainsMouseChanged: containsMouse ? dwell.restart() : dwell.stop()
        }
        Timer { id: dwell; interval: 150; onTriggered: c.fire() }
    }

    Corner { leftSide: true; onFire: root.overview.toggle() }
    Corner {
        leftSide: false
        onFire: {
            const ws = Hyprland.focusedWorkspace
            const onDesktop = ws && ws.toplevels.values.length === 0
            Hyprland.dispatch('hl.dsp.focus({ workspace = "' + (onDesktop ? "previous" : "empty") + '" })')
        }
    }
}
