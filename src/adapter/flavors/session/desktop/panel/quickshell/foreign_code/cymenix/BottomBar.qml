import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Services.SystemTray
import Quickshell.Services.Pipewire
import Quickshell.Bluetooth

PanelWindow {
    id: bar

    required property var appLauncher
    required property var bluetoothMenu
    required property var notifCenter

    anchors {
        bottom: true
        left: true
        right: true
    }

    implicitHeight: Theme.barHeight
    color: "transparent"

    property string currentSubmap: "NORMAL"

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "submap") {
                bar.currentSubmap = event.data.length > 0 ? event.data : "NORMAL"
            }
        }
    }

    PwObjectTracker {
        objects: [
            Pipewire.defaultAudioSink,
            Pipewire.defaultAudioSource
        ]
    }

    IdleInhibitor {
        id: idleInhibit
        window: bar
        enabled: false
    }

    StyledTooltip {
        id: barTooltip
    }

    // Draggable fine-control sliders, opened by clicking their pill. Bottom
    // bar, so they pop up above. Declared here (siblings of the tooltip) and
    // bound to the pills below via id — forward refs resolve at completion.
    SliderPopup {
        id: brightSlider
        placement: "above"
        headerText: "Brightness"
        iconText: "🔆"
        maxPercent: 100
        percent: Brightness.percent
        onMoved: function(v) { Brightness.setPercent(v) }
    }

    SliderPopup {
        id: volSlider
        placement: "above"
        headerText: "Speakers"
        showMute: true
        muted: volPill.audio ? volPill.audio.muted : false
        iconText: (volPill.audio && volPill.audio.muted) ? "🔇" : "🔊"
        maxPercent: 150
        percent: volPill.audio ? Math.round(volPill.audio.volume * 100) : 0
        onMoved: function(v) { if (volPill.audio) volPill.audio.volume = v / 100 }
        onMuteToggled: { if (volPill.audio) volPill.audio.muted = !volPill.audio.muted }
    }

    SliderPopup {
        id: micSlider
        placement: "above"
        headerText: "Microphone"
        showMute: true
        muted: micPill.audio ? micPill.audio.muted : false
        iconText: (micPill.audio && micPill.audio.muted) ? "🚫" : "🎤"
        maxPercent: 150
        percent: micPill.audio ? Math.round(micPill.audio.volume * 100) : 0
        onMoved: function(v) { if (micPill.audio) micPill.audio.volume = v / 100 }
        onMuteToggled: { if (micPill.audio) micPill.audio.muted = !micPill.audio.muted }
    }

    NightLightPopup {
        id: nightPopup
        placement: "above"
    }

    KeylightPopup {
        id: keylightPopup
        placement: "above"
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Theme.barMargin
        anchors.rightMargin: Theme.barMargin
        anchors.topMargin: 0
        anchors.bottomMargin: Theme.barMargin
        spacing: 4

        // -------- LEFT --------

        Rectangle {
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: Theme.pillHeight
            implicitHeight: Theme.pillHeight
            color: "transparent"

            IconImage {
                anchors.fill: parent
                source: Quickshell.iconPath(Settings.panel.launcher.icon)
                implicitSize: parent.height
                smooth: true
                mipmap: true
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: bar.appLauncher.toggle(bar)
            }
        }

        Pill {
            Layout.alignment: Qt.AlignVCenter
            visible: ToplevelManager.toplevels.values.length > 0
            contentPadding: 8

            Row {
                spacing: 4

                Repeater {
                    model: ToplevelManager.toplevels

                    delegate: Rectangle {
                        id: tlButton
                        required property Toplevel modelData

                        readonly property string resolvedIcon: {
                            const appId = (tlButton.modelData.appId || "").toLowerCase()
                            if (!appId) return ""
                            const entry = DesktopEntries.heuristicLookup(appId)
                            if (entry && entry.icon) return entry.icon
                            return appId
                        }

                        // Hides the windows the settings exclude from the taskbar.
                        readonly property bool hiddenFromBar:
                            Settings.panel.taskbar.exclusions.some(e => e.toLowerCase() === (tlButton.modelData.appId || "").toLowerCase())

                        visible: !hiddenFromBar

                        implicitWidth: 44
                        implicitHeight: Theme.pillHeight - 12
                        radius: Theme.innerRadius
                        color: tlHover.containsMouse
                            ? Qt.lighter(Theme.defaultBg, 1.4)
                            : Theme.defaultBg

                        Behavior on color {
                            ColorAnimation { duration: Theme.fadeMs / 2 }
                        }

                        IconImage {
                            anchors.centerIn: parent
                            implicitSize: 24
                            source: Quickshell.iconPath(tlButton.resolvedIcon, "application-x-executable")
                            smooth: true
                            mipmap: true
                        }

                        Rectangle {
                            anchors.bottom: parent.bottom
                            anchors.bottomMargin: 4
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: tlButton.modelData.activated ? 22 : 0
                            height: 2
                            radius: 1
                            color: Theme.activeBg

                            Behavior on width {
                                NumberAnimation { duration: Theme.fadeMs }
                            }
                        }

                        MouseArea {
                            id: tlHover
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                            onClicked: function(mouse) {
                                if (mouse.button === Qt.LeftButton) {
                                    tlButton.modelData.activate()
                                } else if (mouse.button === Qt.MiddleButton) {
                                    tlButton.modelData.fullscreen = !tlButton.modelData.fullscreen
                                } else if (mouse.button === Qt.RightButton) {
                                    tlButton.modelData.close()
                                }
                            }
                        }
                    }
                }
            }
        }

        Item { Layout.fillWidth: true }

        // -------- RIGHT --------

        JsonPill {
            Layout.alignment: Qt.AlignVCenter
            tooltipHost: barTooltip
            tooltipHostWindow: bar
            command: Settings.panel.dictation.status !== null ? Settings.panel.dictation.status : []
            streaming: true
            formatIcons: ({
                "idle": "🟢",
                "recording": "🔴",
                "transcribing": "🟡",
                "stopped": "⚪"
            })
        }

        JsonPill {
            Layout.alignment: Qt.AlignVCenter
            tooltipHost: barTooltip
            tooltipHostWindow: bar
            command: Widgets.keyboardSwitch ? ["sh", "-c", Settings.panel.keyboards.profiles.listing] : []
            intervalMs: Settings.panel.intervals.keyboard_switch.milliseconds
            onLeftClick: () => Quickshell.execDetached(["sh", "-c", Settings.panel.keyboards.profiles.forward_switch])
            onRightClick: () => Quickshell.execDetached(["sh", "-c", Settings.panel.keyboards.profiles.backward_switch])
        }

        Pill {
            id: submapPill
            Layout.alignment: Qt.AlignVCenter
            tooltipHost: barTooltip
            tooltipHostWindow: bar
            tooltipText: bar.currentSubmap === "NORMAL"
                ? "Current Hyprland submap: NORMAL (no submap active)"
                : `Current Hyprland submap: ${bar.currentSubmap}\nPress Mod+Shift+Q to exit`

            Text {
                text: bar.currentSubmap
                color: bar.currentSubmap !== "NORMAL" ? Theme.warningColor : Theme.textColor
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize
                font.bold: true
            }
        }

        Pill {
            id: notifPill
            Layout.alignment: Qt.AlignVCenter
            interactive: true
            tooltipHost: barTooltip
            tooltipHostWindow: bar

            tooltipText: {
                const count = Notifs.count
                let s
                if (count === 0) {
                    s = Notifs.dnd ? "Do Not Disturb active" : "No new notifications"
                } else {
                    s = count + " notification" + (count === 1 ? "" : "s")
                    if (Notifs.dnd) s += "  ·  DND active"
                }
                s += "\n\nLeft-click: notification center\nRight-click: toggle Do Not Disturb"
                return s
            }

            onLeftClicked: bar.notifCenter.toggle(bar)
            onRightClicked: Notifs.toggleDnd()

            Row {
                spacing: 6

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: Notifs.dnd ? "🔕" : "🔔"
                    color: Theme.textColor
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: Notifs.count > 0
                    text: Notifs.count
                    color: Theme.activeBg
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize
                    font.bold: true
                }
            }
        }

        Pill {
            id: idlePill
            Layout.alignment: Qt.AlignVCenter
            interactive: true
            tooltipHost: barTooltip
            tooltipHostWindow: bar
            tooltipText: idleInhibit.enabled
                ? "Idle inhibited — screen stays on. Click to allow sleep."
                : "Sleep allowed. Click to keep screen awake."
            onLeftClicked: idleInhibit.enabled = !idleInhibit.enabled

            Text {
                text: idleInhibit.enabled ? "☀️" : "🌙"
                color: Theme.textColor
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize + 2
                font.bold: true
            }
        }

        Pill {
            id: btPill
            Layout.alignment: Qt.AlignVCenter
            interactive: true
            tooltipHost: barTooltip
            tooltipHostWindow: bar
            visible: Bluetooth.defaultAdapter !== null

            readonly property var adapter: Bluetooth.defaultAdapter
            readonly property int connectedCount: Bluetooth.devices
                ? Bluetooth.devices.values.filter(d => d.connected).length
                : 0
            readonly property bool poweredOn: adapter !== null && adapter.enabled

            // Nerd Font Awesome glyphs — written via fromCodePoint so the
            // file is pure ASCII and editor/git can't mangle the bytes.
            readonly property string btOnIcon: String.fromCodePoint(0xf293)
            readonly property string btOffIcon: String.fromCodePoint(0xf294)

            onLeftClicked: bar.bluetoothMenu.toggle(bar)
            onRightClicked: { if (adapter) adapter.enabled = !adapter.enabled }

            tooltipText: {
                if (!btPill.adapter) return "No Bluetooth adapter"
                if (!btPill.poweredOn) return "Bluetooth is off\nLeft-click: open menu\nRight-click: power on"
                if (btPill.connectedCount === 0) return "Bluetooth on, nothing connected\nLeft-click: open menu\nRight-click: power off"
                const names = Bluetooth.devices.values
                    .filter(d => d.connected)
                    .map(d => "• " + (d.deviceName || d.name || d.address))
                    .join("\n")
                return "Bluetooth on, " + btPill.connectedCount + " connected:\n" + names
                    + "\n\nLeft-click: open menu  ·  Right-click: power off"
            }

            Row {
                spacing: 6

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: btPill.poweredOn ? btPill.btOnIcon : btPill.btOffIcon
                    color: btPill.poweredOn
                        ? (btPill.connectedCount > 0 ? Theme.activeBg : Theme.textColor)
                        : Theme.mutedColor
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize + 8
                    font.bold: true
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: btPill.poweredOn && btPill.connectedCount > 0
                    text: btPill.connectedCount
                    color: Theme.activeBg
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize
                    font.bold: true
                }
            }
        }

        Pill {
            id: trayPill
            Layout.alignment: Qt.AlignVCenter
            visible: SystemTray.items.values.length > 0
            contentPadding: 10

            Row {
                spacing: 10

                Repeater {
                    model: SystemTray.items

                    delegate: Item {
                        id: trayDelegate
                        required property SystemTrayItem modelData

                        readonly property string tooltipText: {
                            const tt = trayDelegate.modelData.tooltipTitle
                                || trayDelegate.modelData.tooltipDescription
                                || ""
                            const title = trayDelegate.modelData.title || ""
                            const id = trayDelegate.modelData.id || ""
                            return tt || title || id
                        }

                        implicitWidth: 26
                        implicitHeight: 26

                        Rectangle {
                            anchors.fill: parent
                            radius: Theme.innerRadius
                            color: trayHover.containsMouse
                                ? Qt.lighter(Theme.defaultBg, 1.4)
                                : Theme.defaultBg

                            Behavior on color {
                                ColorAnimation { duration: Theme.fadeMs / 2 }
                            }
                        }

                        IconImage {
                            anchors.centerIn: parent
                            implicitSize: 20
                            source: trayDelegate.modelData.icon
                            smooth: true
                            mipmap: true
                        }

                        MouseArea {
                            id: trayHover
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                            onEntered: barTooltip.showFor(trayDelegate, trayDelegate.tooltipText, bar)
                            onExited: barTooltip.hide()
                            onClicked: function(mouse) {
                                if (mouse.button === Qt.LeftButton) {
                                    if (trayDelegate.modelData.onlyMenu) {
                                        trayMenu.show(trayDelegate.modelData, trayDelegate, bar, "above")
                                    } else {
                                        trayDelegate.modelData.activate()
                                    }
                                } else if (mouse.button === Qt.MiddleButton) {
                                    trayDelegate.modelData.secondaryActivate()
                                } else if (mouse.button === Qt.RightButton) {
                                    if (trayDelegate.modelData.hasMenu) {
                                        trayMenu.show(trayDelegate.modelData, trayDelegate, bar, "above")
                                    }
                                }
                            }
                            onWheel: function(wheel) {
                                trayDelegate.modelData.scroll(wheel.angleDelta.y, false)
                                wheel.accepted = true
                            }
                        }
                    }
                }
            }
        }

        TrayMenu {
            id: trayMenu
        }

        Pill {
            id: nightPill
            Layout.alignment: Qt.AlignVCenter
            interactive: true
            visible: NightLight.available
            tooltipHost: barTooltip
            tooltipHostWindow: bar

            tooltipText: {
                let s = NightLight.warm ? "Warm light: " + NightLight.temperature + " K" : "Warm light: off"
                s += "\nBrightness: " + NightLight.brightness + "%"
                s += "\n\nClick: controls  ·  Scroll: brightness  ·  Right-click: warm light  ·  Middle: display off"
                return s
            }

            tooltipSuppressed: nightPopup.visible
            onLeftClicked: { barTooltip.hide(); brightSlider.hide(); volSlider.hide(); micSlider.hide(); keylightPopup.hide(); nightPopup.toggleFor(nightPill, bar) }
            onRightClicked: NightLight.toggleWarm()
            onMiddleClicked: NightLight.displayOff()
            onScrolledBy: function(n) { NightLight.setBrightness(NightLight.brightness + n * NightLight.brightnessStep) }

            Text {
                // Fixed-width number like the other pills; icon shows the colour mode.
                text: String(NightLight.brightness).padStart(3, " ") + "% " + (NightLight.warm ? "🌅" : "🔆")
                color: Theme.textColor
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize
                font.bold: true
            }
        }

        Pill {
            id: rgbPill
            Layout.alignment: Qt.AlignVCenter
            interactive: true
            visible: Rgb.available
            tooltipHost: barTooltip
            tooltipHostWindow: bar

            tooltipText: {
                let s = Rgb.on ? "RGB lighting: on, " + Rgb.brightness + "%" : "RGB lighting: off"
                if (Rgb.busy) s += "  (switching…)"
                s += "\nBrightness follows only devices whose effects support it."
                s += "\n\nClick: on / off  ·  Scroll: brightness"
                return s
            }

            onLeftClicked: Rgb.toggle()
            onScrolledBy: function(n) { Rgb.changeBrightness(n > 0 ? Rgb.brightnessStep : -Rgb.brightnessStep) }

            Text {
                // fixed-width number like the other pills; the icon shows on / off
                text: (Rgb.on ? String(Rgb.brightness).padStart(3, " ") + "%" : " off") + (Rgb.on ? " 🌈" : " ⚫")
                color: Theme.textColor
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize
                font.bold: true
            }
        }

        Pill {
            id: keylightPill
            Layout.alignment: Qt.AlignVCenter
            interactive: true
            visible: Keylight.available
            tooltipHost: barTooltip
            tooltipHostWindow: bar

            tooltipText: {
                let s = Keylight.lights.map(l => {
                    const title = l.name.charAt(0).toUpperCase() + l.name.slice(1)
                    if (!l.available) return "Key Light " + title + ": unreachable"
                    if (!l.on) return "Key Light " + title + ": off"
                    return "Key Light " + title + ": on, " + l.brightness + "%, " + l.temperature + " K"
                }).join("\n")
                s += "\n\nClick: controls  ·  Scroll: brightness of all  ·  Right-click: all on / off"
                return s
            }

            tooltipSuppressed: keylightPopup.visible
            onLeftClicked: { barTooltip.hide(); brightSlider.hide(); volSlider.hide(); micSlider.hide(); nightPopup.hide(); keylightPopup.toggleFor(keylightPill, bar) }
            onRightClicked: Keylight.toggle()
            onScrolledBy: function(n) { Keylight.changeBrightness(Math.round(n * 5)) }

            Text {
                // fixed-width number like the other pills; the icon shows on / off
                text: (Keylight.on ? String(Keylight.brightness).padStart(3, " ") + "%" : " off") + (Keylight.on ? " 💡" : " ⚫")
                color: Theme.textColor
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize
                font.bold: true
            }
        }

        Pill {
            id: brightnessPill
            Layout.alignment: Qt.AlignVCenter
            interactive: true
            visible: Brightness.available
            tooltipHost: barTooltip
            tooltipHostWindow: bar

            tooltipText: {
                let s = "Display brightness: " + Brightness.percent + "%"
                if (Brightness.device) s += "\nDevice: " + Brightness.device
                s += "\n\nClick: slider  ·  Scroll: adjust"
                return s
            }

            tooltipSuppressed: brightSlider.visible
            onLeftClicked: { barTooltip.hide(); volSlider.hide(); micSlider.hide(); nightPopup.hide(); keylightPopup.hide(); brightSlider.toggleFor(brightnessPill, bar) }
            onScrolledBy: function(n) { Brightness.setPercent(Brightness.percent + n * 5) }

            Text {
                // padStart keeps the digit field a fixed width (monospace font)
                // so the pill doesn't resize and shove the bar around at 9→10→100%.
                text: String(Brightness.percent).padStart(3, " ") + "% 🔆"
                color: Theme.textColor
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize
                font.bold: true
            }
        }

        Pill {
            id: volPill
            Layout.alignment: Qt.AlignVCenter
            interactive: true
            tooltipHost: barTooltip
            tooltipHostWindow: bar

            readonly property var sink: Pipewire.defaultAudioSink
            readonly property var audio: sink ? sink.audio : null
            readonly property string sinkName: sink
                ? (sink.nickname || sink.description || sink.name || "Audio output")
                : "Audio output"

            tooltipText: {
                let s = "Output: " + volPill.sinkName
                if (volPill.audio) {
                    s += "\nVolume: " + Math.round(volPill.audio.volume * 100) + "%"
                        + (volPill.audio.muted ? "  (muted)" : "")
                }
                s += "\n\nClick: slider  ·  Scroll: adjust  ·  Middle: mute"
                if (Settings.panel.audio.mixer) s += "  ·  Right-click: " + Settings.panel.audio.mixer
                return s
            }

            tooltipSuppressed: volSlider.visible
            onLeftClicked: { barTooltip.hide(); brightSlider.hide(); micSlider.hide(); nightPopup.hide(); keylightPopup.hide(); volSlider.toggleFor(volPill, bar) }
            onMiddleClicked: { if (volPill.audio) volPill.audio.muted = !volPill.audio.muted }
            onRightClicked: {
                if (Settings.panel.audio.mixer) Quickshell.execDetached(["sh", "-c", Settings.panel.audio.mixer])
            }
            onScrolledBy: function(n) {
                if (!volPill.audio) return
                volPill.audio.volume = Math.max(0, Math.min(1.5, volPill.audio.volume + n * 0.03))
            }

            Text {
                // Always show the padded number (monospace → stable width); the
                // trailing icon swaps to 🔇 when muted instead of hiding the level.
                text: {
                    if (!volPill.audio) return "  — 🔊"
                    const v = Math.round(volPill.audio.volume * 100)
                    return `${String(v).padStart(3, " ")}% ${volPill.audio.muted ? "🔇" : "🔊"}`
                }
                color: Theme.textColor
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize
                font.bold: true
            }
        }

        Pill {
            id: micPill
            Layout.alignment: Qt.AlignVCenter
            interactive: true
            tooltipHost: barTooltip
            tooltipHostWindow: bar

            readonly property var src: Pipewire.defaultAudioSource
            readonly property var audio: src ? src.audio : null
            readonly property string srcName: src
                ? (src.nickname || src.description || src.name || "Audio input")
                : "Audio input"

            tooltipText: {
                let s = "Input: " + micPill.srcName
                if (micPill.audio) {
                    s += "\nVolume: " + Math.round(micPill.audio.volume * 100) + "%"
                        + (micPill.audio.muted ? "  (muted)" : "")
                }
                s += "\n\nClick: slider  ·  Scroll: adjust  ·  Middle: mute"
                if (Settings.panel.audio.mixer) s += "  ·  Right-click: " + Settings.panel.audio.mixer
                return s
            }

            tooltipSuppressed: micSlider.visible
            onLeftClicked: { barTooltip.hide(); brightSlider.hide(); volSlider.hide(); nightPopup.hide(); keylightPopup.hide(); micSlider.toggleFor(micPill, bar) }
            onMiddleClicked: { if (micPill.audio) micPill.audio.muted = !micPill.audio.muted }
            onRightClicked: {
                if (Settings.panel.audio.mixer) Quickshell.execDetached(["sh", "-c", Settings.panel.audio.mixer])
            }
            onScrolledBy: function(n) {
                if (!micPill.audio) return
                micPill.audio.volume = Math.max(0, Math.min(1.5, micPill.audio.volume + n * 0.02))
            }

            Text {
                // Fixed-width number (monospace); icon swaps to 🚫 when muted.
                text: {
                    if (!micPill.audio) return "  — 🎤"
                    const v = Math.round(micPill.audio.volume * 100)
                    return `${String(v).padStart(3, " ")}% ${micPill.audio.muted ? "🚫" : "🎤"}`
                }
                color: Theme.textColor
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize
                font.bold: true
            }
        }

        Pill {
            id: clockPill
            Layout.alignment: Qt.AlignVCenter
            tooltipHost: barTooltip
            tooltipHostWindow: bar
            tooltipText: Settings.panel.clock.date !== null
                ? Qt.formatDateTime(clock.now, Settings.panel.clock.date)
                : clock.now.toLocaleDateString(clock.locale, Locale.LongFormat)

            QtObject {
                id: clock
                property date now: new Date()
                readonly property var locale: Settings.panel.clock.locale !== null
                    ? Qt.locale(Settings.panel.clock.locale)
                    : Qt.locale()
            }

            Timer {
                interval: Settings.panel.intervals.clock.milliseconds
                running: true
                repeat: true
                triggeredOnStart: true
                onTriggered: clock.now = new Date()
            }

            Text {
                text: (Settings.panel.clock.time !== null
                    ? Qt.formatDateTime(clock.now, Settings.panel.clock.time)
                    : clock.now.toLocaleTimeString(clock.locale, Locale.ShortFormat)) + " 🕐"
                color: Theme.textColor
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize
                font.bold: true
            }
        }
    }
}
