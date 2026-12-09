import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: bar
    property alias left:   leftRow.data
    property alias center: centerRow.data
    property alias right:  rightRow.data
    // Width the left zone may take without pushing the centre under the right
    // zone (two zone gaps of two spacings each); the window title shrinks into it.
    readonly property real leftRoom: width - 2 * Theme.pad - centerRow.width - rightRow.width - 2 * 2 * 6

    // Dev mode: sit at the bottom and ignore exclusive zones so the live
    // HyprPanel keeps the top edge while this one is being built.
    anchors { left: true; right: true; top: !Kozy.devMode; bottom: Kozy.devMode }
    implicitHeight: Theme.barH
    color: "transparent"
    WlrLayershell.namespace: "kozyrek"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: (Kozy.activePopup?.wantsKeyboard ?? false) ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    exclusionMode: Kozy.devMode ? ExclusionMode.Ignore : ExclusionMode.Auto
    Component.onCompleted: Kozy.bar = bar

    Rectangle {
        anchors.fill: parent
        color: Theme.barBg
        // hairline under the strip, like the macOS menu bar edge
        Rectangle { anchors { left: parent.left; right: parent.right; bottom: parent.bottom } height: 1; color: Theme.veil(0x14) }
    }

    Row {
        id: leftRow
        anchors { left: parent.left; leftMargin: Theme.pad; verticalCenter: parent.verticalCenter }
        spacing: 6
    }
    // Centred while it fits; when a side zone grows into the middle (a connected
    // Bluetooth device's name widens the right one) it slides aside instead of
    // under that zone's pills.
    Row {
        id: centerRow
        x: Math.max(leftRow.x + leftRow.width + spacing,
                    Math.min(rightRow.x - spacing - width, (parent.width - width) / 2))
        anchors.verticalCenter: parent.verticalCenter
        spacing: 6
    }
    Row {
        id: rightRow
        anchors { right: parent.right; rightMargin: Theme.pad; verticalCenter: parent.verticalCenter }
        spacing: 6
    }
}
