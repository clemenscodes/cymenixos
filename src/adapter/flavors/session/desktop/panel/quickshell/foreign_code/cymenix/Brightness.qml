pragma Singleton

// Display backlight brightness, driven by the commands of the backlight of
// the machine (Settings.panel.backlight), each a list of the program and its
// arguments, so the panel never knows its tool.
//
//   Brightness.available — true only when the machine offers a backlight and
//                          it responds (i.e. laptops); the pill hides itself
//                          otherwise.
//   Brightness.percent   — current brightness 0..100
//   Brightness.device    — backlight device name (for tooltips)
//
// External changes (XF86 brightness keys) are picked up by the poll timer.
import QtQuick
import Quickshell.Io

QtObject {
    id: root

    readonly property var backlight: Settings.panel.backlight
    property bool available: false
    property int percent: 0
    property string device: ""

    function _refresh() { if (root.backlight) infoProc.running = true }

    function setPercent(p) {
        if (!root.backlight) return
        const clamped = Math.max(1, Math.min(100, Math.round(p)))
        setProc.command = root.backlight.setting.concat(String(clamped))
        setProc.running = true
    }

    function increase(delta) { root.setPercent(root.percent + delta) }
    function decrease(delta) { root.setPercent(root.percent - delta) }

    // Both commands respond with "<device> <percent>", e.g. "intel_backlight 80",
    // and exit with an error where the machine has no backlight.
    function _parse(text) {
        const line = text.split("\n").map(l => l.trim()).filter(l => l.length > 0)[0]
        if (!line) { root.available = false; return }
        const parts = line.split(" ")
        if (parts.length < 2) { root.available = false; return }
        const pct = parseInt(parts[1])
        if (isNaN(pct)) { root.available = false; return }
        root.device = parts[0]
        root.percent = pct
        root.available = true
    }

    readonly property Timer _poll: Timer {
        running: root.backlight !== null
        interval: Settings.panel.intervals.backlight.milliseconds
        repeat: true
        triggeredOnStart: true
        onTriggered: root._refresh()
    }

    readonly property Process _infoProc: Process {
        id: infoProc
        command: root.backlight ? root.backlight.level : []
        stdout: StdioCollector {
            onStreamFinished: root._parse(this.text)
        }
    }

    readonly property Process _setProc: Process {
        id: setProc
        command: []
        // The setting responds as the level does, so reuse it for instant feedback.
        stdout: StdioCollector {
            onStreamFinished: root._parse(this.text)
        }
    }
}
