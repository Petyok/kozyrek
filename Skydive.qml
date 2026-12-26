import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import "lib/parse.js" as Parse

// Opening the composer is local. The voice shortcut goes straight to the windowless client.
Scope {
    id: root
    property bool expanded: false
    property string phase: "idle"      // idle | connecting | live | stopping
    readonly property bool busy: phase !== "idle"
    property bool voice: false
    property string note: ""
    property string question: ""
    property bool asking: false
    readonly property bool compact: busy && !expanded && !asking

    function show() {
        if (Kozy.activePopup) Kozy.activePopup.open = false
        expanded = true
        Qt.callLater(() => { if (expanded && input.enabled) input.forceActiveFocus() })
    }
    function hide() {
        expanded = false
        note = ""
        if (!busy) input.clear()
    }
    function toggle() { if (expanded || note) hide(); else show() }
    function submit(startVoice) {
        if (asking || (busy && phase !== "live")) return
        const text = Parse.skydiveText(input.text)
        if (!text && !startVoice) return
        if (busy) {
            client.write(text + "\n")
            input.clear()
        } else {
            if (Kozy.activePopup) Kozy.activePopup.open = false
            voice = startVoice
            client.error = ""
            client.endReason = ""
            client.startedAt = Date.now()
            phase = "connecting"
            // Use only the fixed window and workspace actions, never the standalone app's presets.
            const dir = Quickshell.shellDir + "/skydive"
            client.exec(["/usr/bin/env", "PATH=" + dir + ":" + Quickshell.env("HOME") + "/.local/bin:" + Quickshell.env("PATH"),
                         "freefall", "--mode", "linux", "--interactive", "--config", dir + "/session.toml",
                         "--monitors", "focused", "--timeout", "1800", voice ? "--mic" : "--no-mic"])
        }
        hide()  // give the original app its keyboard back before the first action
    }
    function stop() {
        if (!busy || phase === "stopping") return
        phase = "stopping"
        hide()
        asking = false
        if (client.processId) client.signal(2)  // SIGINT also cancels startup, before stdin is read
        deadline.restart()
    }
    function answer(allow) {
        if (!asking || phase !== "live") return
        client.write(allow ? "/allow\n" : "/deny\n")
        asking = false
        question = ""
        hide()
    }
    function receive(line) {
        if (phase === "connecting" && line.startsWith("[READY] ")) {
            phase = "live"
            // A voice shortcut must not submit an unsent draft from the composer.
            if (!voice) {
                client.write(Parse.skydiveText(input.text) + "\n")
                input.clear()
            }
        } else if (line.startsWith("[DISCONNECTED] ") || line.startsWith("[TIMEOUT] ")) {
            client.endReason = Parse.skydiveEnd(line)
        } else if (phase === "live" && line.startsWith("[CONFIRM] ")) {
            const part = line.slice(10)
            if (part === "No pending confirmation." || part.startsWith("Allowed: ")) {
                asking = false
                question = ""
            } else if (part === "Type /allow (or y) to allow, or /deny (or n) to deny.") {
                asking = question.length > 0
            } else {
                question += (question ? "\n" : "") + part
            }
        }
    }

    IpcHandler {
        target: "skydive"
        function open(): void { root.show() }
        function toggle(): void { root.toggle() }
        function voice(): void { if (root.busy) root.stop(); else root.submit(true) }
        function stop(): void { root.stop() }
    }
    // The compositor passes both Esc presses through to the active app.
    Loader {
        active: root.busy
        sourceComponent: GlobalShortcut {
            name: "skydive-escape"
            onPressed: { if (escapeWindow.running) root.stop(); else escapeWindow.start() }
        }
    }
    // Bright active window and click-to-focus while a session runs. One change at a time, so a quick
    // start and stop cannot arrive in the wrong order. The first run undoes what a bar restart left.
    onBusyChanged: desk.sync()
    Component.onCompleted: desk.sync()
    Process {
        id: desk
        property bool applied: false
        function sync() {
            if (running) return
            applied = root.busy
            exec([Quickshell.shellDir + "/skydive/skydive-desk", applied ? "on" : "off"])
        }
        onExited: if (applied !== root.busy) sync()
    }
    Timer { id: escapeWindow; interval: 1000 }
    Timer { id: deadline; interval: 5000; onTriggered: if (client.running) client.signal(9) }
    Process {
        id: client
        property string error: ""
        property string endReason: ""
        property double startedAt: 0
        stdinEnabled: true
        onStarted: if (root.phase === "stopping") client.signal(2)
        stdout: SplitParser { onRead: line => root.receive(line) }
        stderr: SplitParser {
            onRead: line => {
                if (line.startsWith("[COMMAND FAILED] computer.confirm:")) {
                    root.asking = false
                    root.question = ""
                } else if (line.startsWith("freefall: ") || line.startsWith("/usr/bin/env:")) {
                    client.error = line.replace(/^freefall: /, "").slice(0, 240)
                }
            }
        }
        onExited: (code, status) => {
            deadline.stop()
            escapeWindow.stop()
            const stopped = root.phase === "stopping"
            const failed = code !== 0 || status !== 0
            const reason = stopped ? "Stopped locally" : endReason || (failed ? "Freefall failed" : "Freefall disconnected")
            // No commands, transcripts, errors or other remote text in the shell log.
            console.info("Skydive:", reason, "after", Math.round((Date.now() - startedAt) / 1000), "s; exit", code, status)
            root.phase = "idle"
            root.asking = false
            root.question = ""
            root.voice = false
            root.expanded = false
            input.clear()
            if (!stopped) root.note = /not signed in|signed out|sign.in expired/i.test(error)
                ? "Sign in first: freefall --login" : failed && error ? error : reason
        }
    }

    component Action: Rectangle {
        id: control
        required property string label
        signal hit()
        radius: height / 2
        color: hover.hovered || activeFocus ? "#e6ffffff" : "white"
        activeFocusOnTab: true
        Accessible.role: Accessible.Button
        Accessible.name: label
        Accessible.onPressAction: hit()
        Keys.onReturnPressed: hit()
        Keys.onSpacePressed: hit()
        HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
        TapHandler { onTapped: control.hit() }
    }

    PanelWindow {
        id: win
        visible: root.expanded || root.busy || root.note !== ""
        anchors.top: true
        margins.top: Theme.barH + 8
        implicitWidth: root.compact ? 164 : 354
        implicitHeight: stack.implicitHeight
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "kozyrek-skydive"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: root.expanded ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        HyprlandFocusGrab {
            windows: [win]
            active: root.expanded
            onCleared: root.hide()
        }
        Column {
            id: stack
            width: parent.width
            spacing: 6
            focus: true
            Keys.onEscapePressed: root.hide()
            Rectangle {
                width: parent.width
                height: root.compact ? 38 : 52
                radius: height / 2
                readonly property bool blue: root.busy && root.voice && !root.compact
                gradient: Gradient {
                    GradientStop { position: 0; color: capsule.blue ? "#e35083aa" : "#db535962" }
                    GradientStop { position: 1; color: capsule.blue ? "#ec525f92" : "#dc30343d" }
                }
                id: capsule
                border.width: 1; border.color: "#4cffffff"
                Rectangle { anchors.fill: parent; anchors.margins: 2; radius: height / 2; color: "transparent"; border.color: "#16ffffff" }
                Item {
                    anchors { left: parent.left; leftMargin: root.compact ? 15 : 20; right: button.left; rightMargin: 8; top: parent.top; bottom: parent.bottom }
                    Text {
                        anchors.fill: parent
                        verticalAlignment: Text.AlignVCenter
                        visible: !input.visible || !input.text
                        text: root.asking ? "Confirm action" : root.phase === "stopping" ? "Stopping…" : root.phase === "connecting" ? "Connecting…"
                            : root.compact ? (root.voice ? "Listening" : "Sharing screen") : root.busy ? (root.voice ? "Talk or type" : "Type a follow-up") : "Control computer"
                        color: "white"; font.pixelSize: root.compact ? 14 : 18; font.weight: Font.DemiBold
                    }
                    TextInput {
                        id: input
                        anchors.fill: parent
                        visible: root.expanded && !root.asking && (!root.busy || root.phase === "live")
                        enabled: visible
                        focus: true
                        clip: true; selectByMouse: true; maximumLength: 4096
                        verticalAlignment: TextInput.AlignVCenter
                        color: "white"; selectionColor: Theme.accent; font.pixelSize: 18
                        Accessible.name: "Skydive instruction"
                        onAccepted: root.submit(false)
                    }
                    MouseArea {
                        anchors.fill: parent
                        visible: !root.expanded && !root.asking
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.show()
                    }
                }
                Action {
                    id: button
                    anchors { verticalCenter: parent.verticalCenter; right: parent.right; rightMargin: root.compact ? 8 : 9 }
                    width: root.compact ? 23 : 34; height: width
                    readonly property bool send: !root.busy && input.visible && !!input.text.trim()
                    label: send ? "Send instruction" : root.busy ? "Stop sharing" : "Start voice and share screen"
                    color: !root.busy && !send ? "transparent" : "white"
                    onHit: if (root.busy) root.stop(); else root.submit(!send)
                    border.width: activeFocus ? 2 : 0
                    border.color: Theme.accent
                    Text {
                        anchors.centerIn: parent
                        visible: button.send || !root.busy
                        text: button.send ? "\u{F005D}" : "\u{F036C}"
                        font.family: Theme.iconFont; font.pixelSize: 23
                        color: button.send ? "#383f4c" : "white"
                    }
                    Rectangle {
                        anchors.centerIn: parent
                        visible: root.busy && !button.send
                        width: root.compact ? 9 : 13; height: width; radius: 2
                        color: capsule.blue ? "#4c6890" : "#444a54"
                    }
                }
            }
            Rectangle {
                visible: root.asking || !!root.note
                width: parent.width; height: info.implicitHeight + 26; radius: 18
                color: Theme.bg; border.color: Theme.faint
                Column {
                    id: info
                    x: 14; y: 13; width: parent.width - 28; spacing: 10
                    Flickable {
                        width: parent.width; height: Math.min(184, message.implicitHeight)
                        contentHeight: message.implicitHeight; clip: true
                        onContentHeightChanged: contentY = 0
                        Text {
                            id: message
                            width: parent.width; wrapMode: Text.Wrap; textFormat: Text.PlainText
                            text: root.asking ? root.question : root.note
                            color: Theme.text; font.pixelSize: Theme.fontPx + 1
                        }
                    }
                    Row {
                        spacing: 10
                        Action {
                            width: 92; height: 30; label: root.asking ? "Deny" : "Dismiss"
                            onHit: if (root.asking) root.answer(false); else root.hide()
                            Text { anchors.centerIn: parent; text: parent.label; color: "#30343d" }
                        }
                        Action {
                            visible: root.asking
                            width: 92; height: 30; label: "Allow"
                            onHit: root.answer(true)
                            Text { anchors.centerIn: parent; text: parent.label; color: "#30343d" }
                        }
                    }
                }
            }
        }
    }
}
