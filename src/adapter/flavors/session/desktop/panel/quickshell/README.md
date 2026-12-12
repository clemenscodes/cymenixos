# Quickshell

The adapter `quickshell` of the role `flavors.(flavor).session.desktop.panel`: Quickshell with the
`configuration` its settings name, `cymenix` by default, whose directory of QML is
`foreign_code/cymenix` beside this file unless the settings name another, placed at
`.config/quickshell/<name>` in the home of its user. Its part `panel_configuration` replaces the
`PowerMenu.qml` of `cymenix` with the programs of the actions of the login, `lock`, `logout`,
`suspension`, `hibernation`, `restart` and `shutdown`, and leaves out every entry where the flavor
has no login with actions. Where the setting `power_menu.lock` of the port states a `delay`, the
menu locks before it suspends or hibernates and waits that long. It replaces the `Theme.qml` of
`cymenix` with that file filled with the palette of the theme, its background, foreground, accent,
border, shadow, subtext and the states error, warning and success, so every frame of a menu or a
popup takes the border and a charging battery the success, and with the family and the size of the
monospace font, the family and the size of the text font for the summary and the body of a
notification and the family of the symbols font for the emoji, each with the exception of the
appearance of the node laid over it. Without a theme the palette is the neutral grey of
`foreign_code/default_look.json`, without a monospace font its family `monospace` in the size 12 of
the fonts of the appearance, without a text font the monospace font and without a symbols font the
default family of Qt. Where the person has a cursor, the service starts with `XCURSOR_THEME` and
`XCURSOR_SIZE` of the cursor of the appearance with the exception of the node laid over it, so the
panel follows its own cursor even where the session states another. Where the person has icons,
`QS_ICON_THEME` in the session of its user names the theme of icons of the appearance, with the
exception of the node laid over it, and Quickshell looks every icon up in it, since the
configuration `cymenix` names no theme of icons of its own; a configuration of its own that does,
through the pragma `IconTheme`, keeps its own. It replaces the `Widgets.qml` of `cymenix` with the
`widgets` of the `configuration`, each off by default and on only where an adapter of the hardware
of the flavor states its commands, so a widget polls its program only on a machine that has it:
`graphics_load` the command of the load of the first graphics that states one, `keyboard_switch` the
commands of the profiles of the default keyboard, `lighting` the commands of the default lighting
and `key_lights` the lights of `keylight`. It replaces the `Settings.qml` of `cymenix` with the
settings of the port that the QML reads, the night light, the battery, the sensors, the clock with
the locale of the time of the region and, where the clock states no `time`, the format of Qt for the
hour cycle of the region, `HH:mm` or `h:mm AP`, the commands of a click, the exclusions of the
taskbar and the notifications, their position, their width, the expiry of each urgency and their
transition, together with the `intervals`, the `launcher`, the status command of the dictation, the
commands of the hardware and `xdg-open`, which opens a link of a notification through the
associations of the person. A click on the mail starts the stated `mail.client`, or else the command
of the default client of the mail; a click on the sound the stated `audio.mixer`, or else the mixer
of the sound server. The `geometry` of the `configuration`, the `height` and the `margin` of a `bar`
and the `height`, the `radius`, the `inner_radius`, the `spacing` and the `padding` of a `pill`, and
its `animation`, the durations of the `fade` of a color and of the `slide` of a page of the menu of
the tray, fill the `Theme.qml`, each with the value of `cymenix` by default. The `radius` of a pill
is none by default, so a pill takes the `corner_radius` of the shape of the theme, with the
exception of the node laid over it, and without one the 12 of `foreign_code/default_look.json`; a
stated `radius` wins. Its `intervals` are durations: how often the panel reads the `mail`, the
`statistics` of the `kernel` and the `discovery` of the disk and the sensors, the `battery`, the
`backlight`, the `clock`, the `graphics_load`, the `keyboard_switch`, the `lighting` and the
`key_lights`, each with the interval of `cymenix` by default. Its `launcher.icon` names the icon of
the button of the launcher, `start-here` of the naming of icons of freedesktop by default. The pill
of the dictation follows the status command of the dictation only where the flavor of its user has
one. The configuration `cymenix` is an integrated panel: its bars, the launcher of applications, the
center and the popups of the notifications, the menu of power, the menu of Bluetooth, the picker of
emoji and the night light. Since it owns `org.freedesktop.Notifications` itself, the
`notification_service` of the `configuration` is `presence` by default, and the `notifications` of
the interface state the service with `notify-send` of libnotify as its `sender`; a configuration of
its own that serves no notifications states `absence`, the interface states no service, and the user
may state a center of the notifications beside it. The interface states the `presence` of the
`tray`, since the configuration `cymenix` hosts the icons of the status notifier.

It runs as `qs -c <name>`, the service `quickshell` of the graphical session of its user, and
the desktop of the same user binds every chord the port declares to a request over its IPC: the
`chords` of the launcher, the menu of power, the center of the notifications and the picker of
emoji, and the `night_light.chords`: the increase and the decrease of the brightness and of the
temperature, each repeated while the key is down, the warm light, the display off and the
neutral light. A chord the port leaves out binds no key. The neutral light runs
`night-light-reset`, which requests the reset over the IPC and, where Quickshell does not respond,
resets hyprsunset itself through `hyprctl`, so a person always gets the neutral light back, even
while the panel is down.

The configuration `cymenix` reads the values of the kernel it shows, the use of the processor,
the load, the memory and the temperatures, as files in place, and starts a process only at the
interval of the discovery: one for the use of the disk and one that finds the files of the sensors
of the temperature, of the device of `temperature.sensor` first and of every other sensor of the
kernel after, and those of the power supply that `power_supply.sensor` names.

The programs of the user receive the helpers the configuration calls: brightnessctl, wtype,
wl-clipboard, the libraries of the tray and `qs-mail` of its part `mail_count`, which counts the
new mail of every inbox below the directory of the mailboxes the default synchronizer of the mail
of the person states. The configuration `cymenix` is a file of the account, kept as it is in
`foreign_code`.
