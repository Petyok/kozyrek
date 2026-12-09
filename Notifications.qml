import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Services.Notifications

// Notification daemon + popup stack. No history, no center: the user does not
// use them. DND drops notifications on arrival.
Scope {
    id: root
    readonly property int maxShown: 5

    NotificationServer {
        id: server
        keepOnReload: true
        actionsSupported: true
        imageSupported: true
        bodyMarkupSupported: true
        onNotification: n => {
            if (Kozy.dnd && n.appName !== "kozyrek-alarm") { n.dismiss(); return }   // alarms ring through DND
            n.tracked = true      // otherwise the object is gone right after this signal
        }
    }
    // Newest on top, at most maxShown visible; the rest wait untracked-but-alive
    // in trackedNotifications and slide in as cards expire.
    readonly property var shown: server.trackedNotifications.values.slice(-maxShown).reverse()

    // Only themed icons Qt can actually resolve (hicolor + the app's own); an
    // unresolvable name would render as a broken-image checkerboard.
    function themed(name) { return (name && Quickshell.hasThemeIcon(name)) ? Quickshell.iconPath(name) : "" }
    // iconFor always returns a string: "" hides the IconImage and collapses its slot.
    function iconFor(n) {
        void DesktopEntries.applications.values.length   // re-evaluate once the async scan lands
        // Quickshell puts the app icon NAME into `image` as "image://icon/<name>" when
        // the notification carries no real image; resolve it through the theme check
        // so a missing icon hides instead of rendering the provider's checkerboard.
        if (n.image) {
            if (n.image.startsWith("image://icon/")) { var t = themed(n.image.slice("image://icon/".length)); if (t) return t }
            else return n.image.startsWith("/") ? "file://" + n.image : n.image
        }
        if (n.appIcon) return n.appIcon.startsWith("/") ? "file://" + n.appIcon : themed(n.appIcon)
        var e = n.desktopEntry ? DesktopEntries.byId(n.desktopEntry) : null
        if (!e && n.appName) e = DesktopEntries.heuristicLookup(n.appName)
        return themed(e?.icon)
    }

    PanelWindow {
        visible: root.shown.length > 0   // Overlay layer: over fullscreen windows too (games)
        anchors { top: true; right: true }
        margins { top: Theme.barH + 4; right: Theme.pad }
        implicitWidth: 380
        implicitHeight: stack.implicitHeight
        color: "transparent"
        WlrLayershell.namespace: "kozyrek-notifications"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        exclusionMode: ExclusionMode.Ignore

        Column {
            id: stack
            width: parent.width
            spacing: 8
            // macOS banners: a new one slides in from the right, the rest glide into place
            add: Transition {
                NumberAnimation { property: "x"; from: 60; duration: 320; easing.type: Easing.OutCubic }
                NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 220; easing.type: Easing.OutCubic }
            }
            move: Transition {
                NumberAnimation { property: "y"; duration: 260; easing.type: Easing.OutCubic }
            }
            Repeater {
                model: ScriptModel { values: root.shown }
                Rectangle {
                    id: card
                    required property var modelData
                    readonly property var n: modelData
                    readonly property var defaultAction: n.actions.find(a => a.identifier === "default") ?? null
                    width: stack.width
                    implicitHeight: body.implicitHeight + 24
                    radius: 14
                    color: Theme.bg
                    border.width: 1
                    border.color: n.urgency === NotificationUrgency.Critical ? Theme.bad : Theme.faint

                    // Paused while hovered. Critical stays longer but still goes away.
                    // Only shown cards have a delegate, so queued ones keep their full timeout.
                    // expireTimeout is the raw D-Bus value in ms (Quickshell 0.3.1 passes it
                    // through; its docs say seconds); <= 0 is "server default" / "never".
                    Timer {
                        interval: card.n.expireTimeout > 0 ? card.n.expireTimeout
                                : card.n.urgency === NotificationUrgency.Critical ? 15000 : 6000
                        running: !hover.containsMouse
                        onTriggered: card.n.expire()
                    }

                    Row {
                        id: body
                        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12 }
                        spacing: 10
                        IconImage {
                            id: icon
                            source: root.iconFor(card.n)
                            // A path that does not resolve would render Qt's magenta checkerboard.
                            visible: source !== "" && status !== Image.Error
                            implicitSize: 36
                        }
                        Column {
                            width: body.width - (icon.visible ? 46 : 0) - 24
                            spacing: 3
                            Text { text: card.n.summary; color: Theme.text; font.pixelSize: Theme.fontPx; font.bold: true; elide: Text.ElideRight; width: parent.width }
                            Text { visible: text !== ""; text: card.n.body; color: Theme.dim; font.pixelSize: 12; textFormat: Text.StyledText; wrapMode: Text.Wrap; maximumLineCount: 4; elide: Text.ElideRight; width: parent.width }
                            Row {
                                id: actRow
                                // Nested delegates cannot see the outer delegate's id (`card`); hand the
                                // notification down through the Row, reachable as `parent.note`.
                                readonly property var note: card.n
                                visible: note.actions.length > 0
                                spacing: 6
                                Repeater {
                                    model: actRow.note.actions.filter(a => a.identifier !== "default")
                                    Rectangle {
                                        height: 24; width: lbl.implicitWidth + 16; radius: 8
                                        color: bma.containsMouse ? Theme.accent : Theme.veil(0x1e); border.color: Theme.faint
                                        Text { id: lbl; anchors.centerIn: parent; text: modelData.text; color: Theme.text; font.pixelSize: 11 }
                                        MouseArea { id: bma; anchors.fill: parent; hoverEnabled: true; onClicked: { modelData.invoke(); parent.parent.note.dismiss() } }
                                    }
                                }
                            }
                        }
                        Text {
                            text: "✕"; color: Theme.dim; font.pixelSize: 12
                            MouseArea { anchors.fill: parent; onClicked: card.n.dismiss() }
                        }
                    }
                    MouseArea {
                        id: hover
                        anchors.fill: parent
                        hoverEnabled: true
                        z: -1
                        onClicked: { if (card.defaultAction) card.defaultAction.invoke(); card.n.dismiss() }
                    }
                }
            }
        }
    }
}
