import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import "lib/parse.js" as Parse

// Mission Control: every workspace of the focused monitor as a card with live
// window thumbnails. Click a window to focus it, a card to switch to it; Esc or
// a click on the backdrop closes. Opened by a 3-finger swipe up (hyprland.lua).
Scope {
    id: root
    // Mapped only while open: Hyprland's layer fade animates the map and unmap,
    // blurred backdrop included. A QML fade on top of it ends in a one-frame
    // flash of blur when the compositor fades out the already faded surface.
    property bool open: false

    function show() { Hyprland.refreshWorkspaces(); Hyprland.refreshToplevels(); open = true }
    function hide() { open = false }
    function toggle() { open ? hide() : show() }

    // Hyprland runs a Lua config: the legacy "dispatch workspace N" no longer parses there.
    function go(target) { Hyprland.dispatch("hl.dsp.focus({ " + target + " })"); hide() }

    PanelWindow {
        id: win
        visible: root.open
        anchors { top: true; bottom: true; left: true; right: true }
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "kozyrek-overview"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: root.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        readonly property var mon: Hyprland.focusedMonitor
        readonly property real monX: mon?.x ?? 0
        readonly property real monY: mon?.y ?? 0
        readonly property real monW: mon ? mon.width / mon.scale : width
        readonly property real monH: mon ? mon.height / mon.scale : height
        readonly property var spaces: Parse.wsSort(Hyprland.workspaces.values).filter(w => w.monitor === mon)
        readonly property int n: Math.max(1, spaces.length)
        readonly property int cols: n <= 3 ? n : Math.ceil(Math.sqrt(n))
        readonly property int rows: Math.ceil(n / cols)
        readonly property int gap: 36
        readonly property int labelH: 26
        readonly property real cardW: Math.min((width - 120 - (cols - 1) * gap) / cols,
                                               (height - 120 - (rows - 1) * gap - rows * labelH) / rows * monW / monH)
        readonly property real cardH: cardW * monH / monW
        readonly property real s: cardW / monW   // monitor px → card px

        Item {
            anchors.fill: parent
            focus: true
            Keys.onEscapePressed: root.hide()

            Rectangle {
                anchors.fill: parent
                color: "#66000000"
                MouseArea { anchors.fill: parent; onClicked: root.hide() }
            }

            Grid {
                anchors.centerIn: parent
                columns: win.cols
                spacing: win.gap
                scale: root.open ? 1 : 0.94
                Behavior on scale { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }

                Repeater {
                    model: win.spaces
                    Column {
                        id: ws
                        required property var modelData
                        required property int index
                        spacing: 8

                        Rectangle {
                            width: win.cardW; height: win.cardH
                            radius: 10
                            clip: true
                            color: "#1effffff"
                            border.width: ws.modelData.focused ? 2 : 1
                            border.color: ws.modelData.focused ? "#ccffffff" : (cardMa.containsMouse ? "#66ffffff" : "#26ffffff")

                            MouseArea { id: cardMa; anchors.fill: parent; hoverEnabled: true; onClicked: root.go('workspace = "' + ws.modelData.id + '"') }

                            Repeater {
                                model: ws.modelData.toplevels
                                Rectangle {
                                    id: tw
                                    required property var modelData
                                    readonly property var ipc: modelData.lastIpcObject
                                    readonly property string addr: modelData.address.startsWith("0x") ? modelData.address : "0x" + modelData.address
                                    visible: (ipc?.at !== undefined) && !ipc.hidden
                                    x: ((ipc?.at?.[0] ?? 0) - win.monX) * win.s
                                    y: ((ipc?.at?.[1] ?? 0) - win.monY) * win.s
                                    width: (ipc?.size?.[0] ?? 0) * win.s
                                    height: (ipc?.size?.[1] ?? 0) * win.s
                                    z: ipc?.floating ? 1 : 0
                                    radius: 6
                                    color: "#40101420"
                                    ScreencopyView {
                                        anchors.fill: parent
                                        captureSource: root.open ? tw.modelData.wayland : null
                                        live: true
                                    }
                                    Rectangle {   // hover ring over the thumbnail
                                        anchors.fill: parent
                                        radius: 6
                                        color: "transparent"
                                        border.width: 2
                                        border.color: Theme.accent
                                        visible: winMa.containsMouse
                                    }
                                    MouseArea { id: winMa; anchors.fill: parent; hoverEnabled: true; onClicked: root.go('window = "address:' + tw.addr + '"') }
                                }
                            }
                        }
                        Text {
                            text: "Desktop " + (ws.index + 1)
                            color: ws.modelData.focused ? "#eef1fa" : "#a6b6c4d8"   // always on the dark backdrop
                            font.pixelSize: 12
                            anchors.horizontalCenter: parent.horizontalCenter
                        }
                    }
                }
            }
        }
    }
}
