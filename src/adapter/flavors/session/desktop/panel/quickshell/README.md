# Quickshell

The adapter `quickshell` of the role `flavors.(flavor).session.desktop.panel`: Quickshell
with the `configuration` its settings name, `cymenix` by default, whose directory of
QML is `foreign_code/cymenix` beside this file unless the settings name another, placed at
`.config/quickshell/<name>` in the home of its user. Its part `panel_configuration` replaces the
`Theme.qml` of `cymenix` with that file filled with the palette of the theme and the family and
the size of the monospace font of the appearance, each with the exception of the appearance of the
node laid over it, or with the look of `foreign_code/default_look.json` where the person has
neither. The configuration `cymenix` is an integrated
panel: its bars, the launcher of applications, the center and the popups of the notifications,
the menu of power, the menu of Bluetooth, the picker of emoji and the night light.

It runs as `qs -c <name>`, the service `quickshell` of the graphical session of its user, and
the desktop of the same user binds the keys that request its parts over its IPC: the launcher
(`SUPER + D`), the menu of power (`SUPER + BACKSPACE`), the notifications (`SUPER + N`) and
the emoji (`SUPER + SEMICOLON`), and its night light: brighter, darker, warmer and cooler with
`SUPER + ALT` and the arrows, each repeated while the key is down, the warm light with
`SUPER + ALT + N`, the display off with `SUPER + ALT + D`, and the neutral light with
`SUPER + ALT + BACKSPACE`.

The programs of the user receive the helpers the configuration calls: brightnessctl, wtype,
wl-clipboard, the libraries of the tray and `qs-mail` of its part `mail_count`, which counts the
new mail of every inbox below the directory of the mailboxes the synchronization of the mail of the
person states. The configuration `cymenix` is a file of the account, kept as it is in
`foreign_code`.
