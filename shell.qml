//@ pragma UseQApplication
// ^ needed for tray menus (QsMenuAnchor); takes effect on restart, not reload.
import QtQuick
import Quickshell
import Quickshell.Io
import "modules" as M
import "zhor" as Z

ShellRoot {
    Bar {
        left:   [ M.Power {}, M.Workspaces {}, M.WindowTitle {} ]
        // The clock sits at the right end, as on macOS; the centre only holds
        // the screen-recording pill while it records.
        center: [ M.ScreenRec { id: screenrec } ]
        // Overflow first: Windows 7's "show hidden icons" chevron, left of the
        // notification icons. Rec, КРЕПОСТНОЙ, omp chat, TV and the tray live in its
        // popup and step out onto the bar while `loud`; Rec then comes right after it,
        // so its changing width shifts no other pill.
        right:  [ M.Overflow { items: [rec, krep, collabPill, tvPill] }, M.Rec { id: rec }, Z.Zhor { id: zhor; fsActive: Kozy.fsActive; cBg: Theme.bg; cAccent: Theme.accent; cText: Theme.text; cDim: Theme.dim; cFaint: Theme.faint; cWarn: Theme.warn; cBad: Theme.bad; cPill: "transparent"; pillEdge: false; pillRadius: Theme.pillRadius; implicitHeight: Theme.pillH; anchors.verticalCenter: parent.verticalCenter }, M.Krepostnoy { id: krep }, M.Collab { id: collabPill; svc: collab }, M.Vpn {}, M.Layout {}, M.Tv { id: tvPill; on: tv.open; onClicked: tv.toggle() }, M.Dnd {}, M.Volume {}, M.Ping { id: pingPill }, M.Network { ping: pingPill }, M.Bluetooth {}, M.Battery {}, M.Clock {} ]
    }
    Osd {}
    Dictation { id: dict }
    Tv { id: tv }
    Collab { id: collab }
    Overview { id: overview }
    Corners { overview: overview }
    Switcher {}
    // Two notification daemons cannot share the D-Bus name; in dev mode the
    // live HyprPanel owns it, so this stays unloaded there.
    Loader { active: !Kozy.devMode; sourceComponent: Notifications {} }

    IpcHandler {
        target: "overview"
        function open(): void { overview.show() }
        function close(): void { overview.hide() }
        function toggle(): void { overview.toggle() }
    }
    IpcHandler {
        target: "zhor"
        function toggle(): void { zhor.toggle() }
    }
    IpcHandler {
        target: "dnd"
        function toggle(): void { Kozy.dnd = !Kozy.dnd }
    }
    IpcHandler {
        target: "rec"
        function toggle(): void { rec.toggle() }
        function refresh(): void { rec.refresh() }
    }
    IpcHandler {
        target: "screenrec"
        function refresh(): void { screenrec.refresh() }
    }
    IpcHandler {
        target: "dict"
        function toggle(): void { dict.toggle() }
    }
    IpcHandler {
        target: "tv"
        function toggle(): void { tv.toggle() }
        function key(names: string): void { tv.key(names) }
    }
    IpcHandler {
        target: "collab"
        function toggle(): void { collab.toggle() }
    }
}
