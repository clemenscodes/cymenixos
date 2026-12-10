# Quickshell

The adapter `quickshell` of the role `flavors.(flavor).session.desktop.panel`: Quickshell
with the `configuration` its settings name, `cymenix` by default, whose directory of
QML is `foreign_code/cymenix` beside this file unless the settings name another, placed at
`.config/quickshell/<name>` in the home of its user. Its part `panel_configuration` replaces the
`PowerMenu.qml` of `cymenix` with the programs of the actions of the login, `lock`, `logout`,
`suspension` and `hibernation` after a lock, `restart` and `shutdown`, and leaves out every entry
where the flavor has no login with actions. It replaces the
`Theme.qml` of `cymenix` with that file filled with the palette of the theme and the family and
the size of the monospace font of the appearance, each with the exception of the appearance of the
node laid over it, or with the look of `foreign_code/default_look.json` where the person has
neither. Where the person has icons, `QS_ICON_THEME` in the session of its user names the theme
of icons of the appearance, with the exception of the node laid over it, and Quickshell looks every
icon up in it, since the configuration `cymenix` names no theme of icons of its own; a
configuration of its own that does, through the pragma `IconTheme`, keeps its own. It
replaces the `Widgets.qml` of `cymenix` with the `widgets` of the `configuration`, each off by
default, so a widget polls its program only on a machine that has it: `graphics_load` the load of
the graphics through `qs-nvidia`, `keyboard_switch` the keyboard of `wootswitch`, `lighting` the
lighting of `rgb-status` and `key_lights` the lights of `keylight`. The
configuration `cymenix` is an integrated panel: its bars, the launcher of applications, the center
and the popups of the notifications, the menu of power, the menu of Bluetooth, the picker of emoji
and the night light. Since it owns
`org.freedesktop.Notifications` itself, the `notification_service` of the `configuration` is
`presence` by default, and the interface states it; a configuration of its own that serves no
notifications states `absence`, so the user may state a center of the notifications beside it.

It runs as `qs -c <name>`, the service `quickshell` of the graphical session of its user, and
the desktop of the same user binds the keys that request its parts over its IPC: the launcher
(`SUPER + D`), the menu of power (`SUPER + BACKSPACE`), the notifications (`SUPER + N`) and
the emoji (`SUPER + SEMICOLON`), and its night light: brighter, darker, warmer and cooler with
`SUPER + ALT` and the arrows, each repeated while the key is down, the warm light with
`SUPER + ALT + N`, the display off with `SUPER + ALT + D`, and the neutral light with
`SUPER + ALT + BACKSPACE`. The neutral light runs `night-light-reset`, which requests the reset
over the IPC and, where Quickshell does not respond, resets hyprsunset itself through `hyprctl`, so
a person always gets the neutral light back, even while the panel is down.

The configuration `cymenix` reads the values of the kernel it shows every second, the use of the
processor, the load, the memory and the temperatures, as files in place, and starts a process only
every 30 seconds: one for the use of the disk and one that finds the files of the sensors of the
temperature.

The programs of the user receive the helpers the configuration calls: brightnessctl, wtype,
wl-clipboard, the libraries of the tray and `qs-mail` of its part `mail_count`, which counts the
new mail of every inbox below the directory of the mailboxes the default synchronizer of the mail
of the person states. The configuration `cymenix` is a file of the account, kept as it is in
`foreign_code`.
