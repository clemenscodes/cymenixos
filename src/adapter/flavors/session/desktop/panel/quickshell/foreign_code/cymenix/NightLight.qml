pragma Singleton

// Night light and software dimming through the commands of the night light of
// the person, which Settings.panel.night_light states (null without one), each
// as a list of the program and its arguments.
//
//   NightLight.available  : the night light responds to its status command
//   NightLight.warm       : warm colour temperature active (false = neutral)
//   NightLight.temperature: warm temperature in K
//   NightLight.brightness : brightness in percent
//
// The night light runs as a service of the session and starts neutral; this
// singleton pushes changes through its commands once its status responds.
// Changes are coalesced so dragging a slider does not spawn a process per pixel.
//
// Keybinds reach it through `qs ipc -c cymenix call nightlight <function>`, so the
// pill always shows the real state. Brightness may go down to black; the reset
// keybind is the way back without seeing anything.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

QtObject {
    id: root

    readonly property var light: Settings.panel.night_light
    readonly property bool present: root.light !== null
    readonly property int minTemperature: root.present ? root.light.temperature.minimum : 0
    readonly property int maxTemperature: root.present ? root.light.temperature.maximum : 0
    readonly property int minBrightness: 0
    readonly property int brightnessStep: root.present ? root.light.brightness.increment : 0
    readonly property int temperatureStep: root.present ? root.light.temperature.increment : 0

    property bool available: false
    property bool warm: false
    property int temperature: root.present ? root.light.temperature.warmth : 0
    property int brightness: 100

    function setWarm(on) {
        root.warm = on
        root._schedule()
    }

    function toggleWarm() { root.setWarm(!root.warm) }

    function setTemperature(k) {
        root.temperature = Math.max(root.minTemperature, Math.min(root.maxTemperature, Math.round(k / 50) * 50))
        if (root.warm) root._schedule()
    }

    function setBrightness(p) {
        root.brightness = Math.max(root.minBrightness, Math.min(100, Math.round(p)))
        root._schedule()
    }

    function reset() {
        root.warm = false
        root.brightness = 100
        root._schedule()
    }

    // Turns the monitor off (DPMS); everything keeps running. The delay lets the
    // click that triggered it finish, so it does not wake the display right away.
    function displayOff() {
        displayOffTimer.restart()
    }

    readonly property Timer _displayOffTimer: Timer {
        id: displayOffTimer
        interval: 1500
        onTriggered: Hyprland.dispatch('hl.dsp.dpms({ action = "off" })')
    }

    // ----- push state to the night light (coalesced) -----

    property bool _dirty: false

    function _schedule() {
        root._dirty = true
        if (!applyProc.running) applyTimer.restart()
    }

    function _shellText(words) {
        return words.map(word => "'" + word.replace(/'/g, "'\\''") + "'").join(" ")
    }

    function _apply() {
        if (!root.available || !root._dirty) return
        root._dirty = false
        const commands = root.light.commands
        const colour = root.warm
            ? commands.temperature.concat(String(root.temperature))
            : commands.identity
        const dimming = commands.brightness.concat(String(root.brightness))
        applyProc.command = [
            "sh", "-c",
            root._shellText(colour) + " >/dev/null && " + root._shellText(dimming) + " >/dev/null"
        ]
        applyProc.running = true
    }

    readonly property Timer _applyTimer: Timer {
        id: applyTimer
        interval: 40
        onTriggered: root._apply()
    }

    readonly property Process _applyProc: Process {
        id: applyProc
        onExited: function(exitCode) {
            if (exitCode !== 0) {
                // The night light went away; push the state again once it responds.
                root.available = false
                root._dirty = true
                probeTimer.restart()
            } else if (root._dirty) {
                applyTimer.restart()
            }
        }
    }

    // ----- keybinds -----

    readonly property IpcHandler _ipc: IpcHandler {
        target: "nightlight"

        function brighter(): void { root.setBrightness(root.brightness + root.brightnessStep) }
        function darker(): void { root.setBrightness(root.brightness - root.brightnessStep) }
        function warmer(): void {
            root.setTemperature(root.temperature - root.temperatureStep)
            if (!root.warm) root.setWarm(true)
        }
        function cooler(): void {
            root.setTemperature(root.temperature + root.temperatureStep)
            if (!root.warm) root.setWarm(true)
        }
        function toggleWarm(): void { root.toggleWarm() }
        function reset(): void { root.reset() }
        function displayOff(): void { root.displayOff() }
    }

    // ----- the service of the night light -----

    // Probe the night light until it responds, then push the state to it.
    readonly property Process _probe: Process {
        id: probe
        command: root.present ? root.light.commands.status : []
        running: root.present
        onExited: function(exitCode) {
            if (exitCode === 0) {
                root.available = true
                root._dirty = true
                root._apply()
            } else {
                root.available = false
                probeTimer.restart()
            }
        }
    }

    readonly property Timer _probeTimer: Timer {
        id: probeTimer
        interval: 1000
        onTriggered: probe.running = true
    }
}
