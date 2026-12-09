import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

// A dropdown under a bar pill. Positioning comes from PopupAnchor (no manual
// margins), click-away from HyprlandFocusGrab: a full-screen catcher window on
// the Top layer would cover the bar itself (also Top) and eat clicks on every
// other pill while a popup is open.
PopupWindow {
    id: popup
    required property Item pill
    property bool open: false
    property int contentWidth: 320
    // A grabbing xdg_popup (grabFocus) is refused for a layer surface that takes no
    // keyboard input, so popups with text fields instead ask the bar to switch its
    // layer to on-demand keyboard focus while they are open (see Bar.qml).
    property bool wantsKeyboard: false
    default property alias content: col.data

    // Set on open, not as bindings: `anchor.item: pill` stays null when the
    // window is not known at construction time (verified 2026-09-07).
    anchor.edges: Edges.Bottom
    anchor.gravity: Edges.Bottom
    anchor.margins.top: 6
    anchor.adjustment: PopupAdjustment.SlideX | PopupAdjustment.FlipY

    visible: open && !Kozy.fsActive
    color: "transparent"
    implicitWidth: contentWidth
    implicitHeight: col.implicitHeight + 32

    onOpenChanged: {
        if (open) {
            appear.restart()
            anchor.window = Kozy.bar
            // A pill living in the overflow popup has no place on the bar: hang off the chevron.
            anchor.item = Kozy.overflow?.holds(pill) ? Kozy.overflow : pill
            anchor.updateAnchor()
            if (Kozy.activePopup && Kozy.activePopup !== popup) Kozy.activePopup.open = false
            Kozy.activePopup = popup
        } else if (Kozy.activePopup === popup) {
            Kozy.activePopup = null
        }
    }

    HyprlandFocusGrab {
        windows: [popup]
        active: popup.open
        onCleared: popup.open = false
    }

    // macOS menu: fades in while dropping a few pixels into place
    Rectangle {
        id: sheet
        anchors.fill: parent
        radius: 18
        color: Qt.rgba(Theme.bg.r, Theme.bg.g, Theme.bg.b, 1)   // popups get no blur behind: solid, or the window below reads through
        border.color: Theme.faint
        border.width: 1
        opacity: 0
        transform: Translate { id: drop }
        ParallelAnimation {
            id: appear
            NumberAnimation { target: sheet; property: "opacity"; from: 0; to: 1; duration: 180; easing.type: Easing.OutCubic }
            NumberAnimation { target: drop; property: "y"; from: -6; to: 0; duration: 240; easing.type: Easing.OutCubic }
        }
        focus: popup.open
        Keys.onEscapePressed: popup.open = false
        Column {
            id: col
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 16 }
            spacing: 10
        }
    }
}
