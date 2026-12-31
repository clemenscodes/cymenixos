# Quickshell

The adapter `quickshell` of the role `flavors.(flavor).session.desktop.panel`: Quickshell with the
`configuration` its settings name, `cymenix` by default, whose directory of QML is
`foreign_code/cymenix` beside this file unless the settings name another, written at
`.config/quickshell/<name>` in the home of its user. Its part `panel_configuration` adds the
singleton `Commands.qml` to `cymenix`, which the adapter writes with the programs of the actions of
the login, `lock`, `logout`, `suspension`, `hibernation`, `restart` and `shutdown`, each a list of
arguments. The menu of power reads its commands there and hides every action with an empty list, so
every entry where the flavor has no login with actions. Where the setting `power_menu.lock` of the
port states a `delay`, the menu locks before it suspends or hibernates and waits that long. It
replaces the `Theme.qml` of
`cymenix` with that file filled with the palette of the theme, its background, foreground, accent,
border, shadow, subtext and the states error, warning and success, so every frame of a menu or a
popup takes the border and a charging battery the success, and with the family and the size of the
monospace font, the family and the size of the text font for the summary and the body of a
notification and the family of the symbols font for the emoji, each with the exception of the
appearance of the node laid over it. Without a theme the palette is the neutral grey of
`foreign_code/default_look.json`, without a monospace font its family `monospace` in the size 12 of
the fonts of the appearance, without a text font the monospace font and without a symbols font the
default family of Qt. Where the account has a cursor, the service starts with the
`session_variables` of the cursor of the appearance, which name its theme and its size, so the
panel names no variable of a cursor itself; a panel that declines the cursor starts without them,
while an exception of the name or the size of the cursor at the panel leaves them as the cursor
states them. Where the account has icons,
`QS_ICON_THEME` in the session of its user names the theme of icons of the appearance, with the
exception of the node laid over it, and Quickshell looks every icon up in it, since the
configuration `cymenix` names no theme of icons of its own; a configuration of its own that does,
through the pragma `IconTheme`, retains its own. It adds the singleton `Widgets.qml` to `cymenix` with
the `widgets` of the `configuration`, each off by default and on only where an adapter of the
hardware of the flavor states its commands, so a widget polls its program only on a machine that has
it:
`graphics_load` the command of the load of the first graphics that states one, `keyboard_switch` the
commands of the profiles of the default keyboard and `lighting` the commands of the default
lighting, and `audio`, on where the flavor has the sound server of
its user, `flavors.(flavor).session.audio`, and off without one, so the bar leaves out the pills
of the output and the input of the sound, which follow the default sink and source of the module
`Quickshell.Services.Pipewire`. It replaces the `Settings.qml` of `cymenix` with the
settings of the port that the QML reads, the night light, its range and its commands, each as a
list of the program and its arguments, from the
interface of the night light of its user, `flavors.(flavor).session.desktop.night_light`, or none
without one, so the pill of the light stays hidden, the levels of the battery with the `device` of the
battery of the hardware, `flavors.(flavor).hardware.battery`, or none without one, the sensors, the clock with
the locale of the time of the region and, where the clock states no `time`, the format of Qt for the
hour cycle of the region, `HH:mm` or `h:mm AP`, the commands of a click, the exclusions of the
taskbar and the notifications, their position, their width, the expiry of each urgency and their
transition, under the keys the QML reads: `horizontal` and `vertical` for the alignments of the
position, `low`, `normal` and `critical` for the urgencies, and `toggle` for the `toggling` of the
lighting, together with the `intervals`, the `launcher`, the status command of the dictation, the
commands of the hardware and the `program` of the opening of the account,
`flavors.(flavor).applications.associations.opening`, which opens a link of a notification, or
none without an opening, so a link of a notification then opens nothing. A click on the mail starts the stated `mail.client`, or else the command
of the default client of the mail; a click on the sound the stated `audio.mixer`, or else the mixer
of the sound server. The `geometry` of the `configuration`, the `height` and the `margin` of a `bar`
and the `height`, the `radius`, the `inner_radius`, the `spacing` and the `padding` of a `pill`, and
its `animation`, the durations of the `fade` of a color and of the `slide` of a page of the menu of
the tray, fill the `Theme.qml`, each with the value of `cymenix` by default. The `radius` of a pill
is none by default, so a pill takes the `corner_radius` of the shape of the theme, with the
exception of the node laid over it, and without one the 12 of `foreign_code/default_look.json`; a
stated `radius` wins. Its `intervals` are durations: how often the panel reads the `mail`, the
`statistics` of the `kernel` and the `discovery` of the disk and the sensors, the `battery`, the
`backlight`, the `clock`, the `graphics_load`, the `keyboard_switch` and the `lighting`, each with
the interval of `cymenix` by default. Its `launcher.icon` names the icon of
the button of the launcher, `start-here` of the naming of icons of freedesktop by default. The pill
of the dictation follows the status command of the dictation only where the flavor of its user has
one. The configuration `cymenix` is an integrated panel: its bars, the launcher of applications, the
center and the popups of the notifications, the menu of power, the menu of Bluetooth, the picker of
emoji and the night light, which it changes through the `temperature`, `identity` and
`brightness` commands of the interface of the night light once its `status` responds, and again
once it responds after an error. Since it owns `org.freedesktop.Notifications` itself, the
`notification_service` of the `configuration`, a boolean, is `true` by default, and the `notifications` of
the interface state the service with `notify-send` of libnotify as its `sender`; a configuration of
its own that serves no notifications states `false`, the interface states no service, and the user
may state a center of the notifications beside it. A panel that serves the notifications beside a
center of `flavors.(flavor).session.desktop.notifications` is the error
`notification_service_collision` at its `configuration.notification_service`. The interface states the `tray` as `true`, since the configuration `cymenix` hosts the icons of the status notifier.

It runs as `qs -c <name>`, the service `quickshell` of the graphical session of its user, and
the desktop of the same user binds every chord the port declares to a request over its IPC: the
`chords` of the launcher, the menu of power, the center of the notifications and the picker of
emoji, and the `night_light.chords`: the increase and the decrease of the brightness and of the
temperature, each repeated while the key is down, the warm light, the display off and the
neutral light. A chord the port leaves out binds no key, and where the flavor has no night light,
only the chord of the display off binds a key. The neutral light runs `night-light-reset`, which
requests the reset over the IPC and, where Quickshell does not respond, runs the `identity` and the
`brightness` 100 of the night light itself, so an account always gets the neutral light back, even
while the panel is down.

The configuration `cymenix` follows the compositor through the module `Quickshell.Hyprland`: the
workspaces of the top bar with their focus and the windows that request attention, the activation
of a workspace by a click and of its neighbours by the wheel, the submap of the bottom bar and the
display off of the night light. It needs the control protocol `hyprland_socket` of the desktop,
which the desktop structures of the platform Linux name, and a panel cannot read the interface of the desktop without a
cycle of the assembly, since it offers its key bindings to the desktop. So the
`protocols` of the `configuration` state what its QML speaks as its requirements: the `control`
protocols, `hyprland_socket` by default, which it offers to the desktop in the channel `desktop`,
and the desktop refuses at the evaluation a protocol its compositor does not serve; and the `audio`
protocols, `pipewire` by default, since the bottom bar follows the volume of the default output
and input through the service of PipeWire of Quickshell, which it checks against the protocols
the sound server of its user offers in the channel `audio`, so a sound server without one of them
is an error at `configuration.protocols.audio`. A configuration of its own states the protocols
its QML speaks, or none. It names a protocol, never an adapter.

The configuration `cymenix` reads the values of the kernel it shows, the use of the processor,
the load, the memory and the temperatures, as files, and starts a process only at the
interval of the discovery: one for the use of the disk and one that finds the files of the sensors
of the temperature, of the device of `temperature.sensor` first and of every other sensor of the
kernel after, and those of the power supply that `power_supply.sensor` names.

The pill of the brightness reads and sets the backlight only through the `level` and the `setting`
of the backlight of the machine, which `Settings.qml` names, each as a list of the program and its
arguments, and stays hidden without one. The
programs of the user receive the helpers the configuration calls: wtype,
wl-clipboard, the libraries of the tray and `qs-mail` of its part `mail_count`, which counts the
new mail of every inbox below the `mailbox_directory` of every synchronizer of the mail of the
account, which the port reads as `mail.synchronization`. Where the panel serves the notifications, a mailbox that
states an announcement announces its new mail through the `sender` of the panel, with the summary
and the body of the push of the synchronizer, as the synchronizer would; a panel that serves no
notifications announces nothing, and the synchronizer then sends through the center of the
account. The configuration `cymenix` is a file of the account, retained as it is in
`foreign_code`.

The singleton `Parts.qml` of `cymenix` has six lists of URLs, `topLeft`, `topCenter`, `topRight`,
`bottomLeft`, `bottomCenter` and `bottomRight`, each empty. A tree that installs `cymenix` itself may
replace it. A bar loads the parts of a side after its own pills and those of the center in its
middle, and sets `tooltipHost` and `tooltipHostWindow` of every loaded part, which a part has as
`Pill` has them.

Beside the dependencies of its port, it depends on what its widgets read, each only where the flavor
has it: the dictation of its user, `flavors.(flavor).applications.dictation`, as
`applications.dictation`, for the command that follows its state, the opening of its user,
`flavors.(flavor).applications.associations.opening`, as `applications.opening`, for the links of
a notification, and the graphics, the keyboards and the lighting of the hardware of its flavor, as `hardware.graphics`,
`hardware.keyboards` and `hardware.lighting`, for the commands of their load, their profiles and
their lights.

Its key bindings reach the desktop through its interface, `key_bindings`. It offers the control
protocols it requires, the sockets the desktop serves, as its realization in the channel `desktop`
of the interface linux, and its programs, files and session in the channel `home`.

Where it serves the notifications itself, it offers their `sender` in the channel `notifications` of the interface
`linux`, which a hardware token reads to decide on the notification of a touch.

For the check of a machine, its home offers in its `probes` the probe `panel`, which passes while
the quickshell of its configuration runs for the account, and, where it serves the notifications,
the probes `notification` and `notification_service` of the family `notification_probe`.
