# Panel

The port `flavors.(flavor).session.desktop.panel`, an `Option` of a list of adapters: every panel
of the desktop, with its bars and their menus, side by side, which its node selects by name in
`adapter`, such as `adapter = [ "quickshell" ];`, with the settings of each under
`adapters.<name>`.

Its interface states what a panel offers the other roles of its user:

- `notifications`, the `notification_service` of `src/core/desktop` where the panel owns
  `org.freedesktop.Notifications` on the session bus of its user, with the `sender` of a
  notification, and none where it does not. An integrated panel, such as `quickshell`, brings the
  launcher of applications and the notifications of the desktop as well. A user has exactly one
  service of the notifications, so every panel reads the port
  `flavors.(flavor).session.desktop.notifications`, and a panel that serves them beside a center of
  that port is an error of the evaluation, never a race of the session bus over who takes the name
  first.
- `tray`, a boolean, `true` where the panel hosts the icons of the status notifier of applications
  and `false` where it does not, so an applet shows its icon only where a panel hosts it.

Every panel reads the actions of the login of its flavor, `flavors.(flavor).session.login`, where
the flavor has one, so the menu of power locks, logs out, suspends, hibernates, restarts and shuts
down through the programs of the login alone. It reads the theme, the icons, the cursor and the
fonts of text, of code and of symbols of the appearance of its user, the region of its user,
`flavors.(flavor).region`, for the formats of the clock and the date, the sound server of its
user, `flavors.(flavor).session.audio`, for the mixer, the night light of its user,
`flavors.(flavor).session.desktop.night_light`, for the range and the commands of the light, the
backlight of the machine, `flavors.(flavor).display.backlight`, for the level and the setting of
the brightness of the displays, the battery of the machine, `flavors.(flavor).hardware.battery`, for
the `device` of the battery its interface names, and the
clients of the mail of its user, so a click opens the default client of the mail. It reads each only where the flavor has it, so a
panel shows a part only where there is one. What only a part of one panel reads, such as a widget
of the hardware, is a dependency of that adapter.

Every panel receives the `mail.mailboxes` of the synchronizers of the mail of its user, each with
its `directory` relative to the home and its `announcement`, the `summary` and the optional `body`
of the notification of new mail, or none. A synchronizer states an announcement only where its
user has no center of the notifications, so a panel that serves the notifications announces the
new mail of that mailbox itself and every new mail yields exactly one notification. The panel
receives the mailboxes instead of reading the synchronizers, since a synchronizer reads the center
of the notifications, which every panel reads as well.

The settings of the port are what every panel needs, and every default is neutral: the default of
the program itself, or nothing, never the choice of an account. An account or a machine declares the
rest.

- `appearance` is the exception of the appearance of `core.appearance` for the panels alone, and
  `region` the exception of the region of `core.region`; each states a value that wins over the
  port, or `null`, such as `appearance.theme = null` or `region = null`, so the panels decline the theme, a font, the cursor or the
  region of the account.
- `chords` are the desktop chords that open the parts of a panel: `launcher`, `power_menu`,
  `notification_center` and `emoji_picker`, each none by default, so a panel binds no key the
  account did not declare.
- `night_light` has the `chords` of the night light, `brightness` and `temperature` each with
  its `increment` and `decrement`, which repeat while the key is down, and `warmth`, `display` and
  `reset`, each none by default. The range of the light is a setting of the port of the night
  light, which a panel reads through its interface.
- `power_menu.lock` is none by default, so the menu suspends and hibernates at once; where it
  states a `delay`, a duration, the menu locks first and waits that long.
- `battery.levels` has the percents `warning` and `danger` at which a panel warns about the
  battery, none by default; a panel shows the battery only where the flavor has one.
- `temperature.sensor` names a device below `/sys/devices` whose sensors of the temperature a
  panel shows first and core by core, a value of the hardware, and `temperature.danger` the
  degrees Celsius at which it warns, each none by default.
- `power_supply.sensor` names the sensor of the power supply among the sensors of the kernel,
  such as `corsairpsu`, a value of the hardware, none by default.
- `clock` has the formats of Qt for the `time` and the `date`, none by default, so a panel shows
  the hour cycle and the formats of the time of the region, or of its process where the account
  has no region.
- `mail.client`, `audio.mixer` and `graphics_load.monitor`, each a list of the program and its
  arguments, are the commands a click on the mail,
  on the sound and on the load of the graphics starts, none by default, so a click starts the
  default client of the mail and the mixer of the sound server; a stated command wins over them.
- `taskbar.exclusions` lists the application identifiers the taskbar hides, none by default.
- `notifications` is the presentation of the notifications of `src/core/desktop`, the same
  structure the port of the notifications states, for a panel that serves them itself: their
  `position`, `expiry`, `popup` and `transition`, each with the default of that structure.

Its interface also offers its `key_bindings`, which the desktop reads. A panel reads no interface
of the desktop, since the desktop depends on the panels for those bindings and a dependency back
on the desktop is a cycle of the assembly. A panel whose program follows the state of the
compositor, such as its workspaces, offers the control protocol it speaks, a socket of the system,
in the `control_protocols` of the channel `desktop` of the interface `linux` instead, and the
desktop refuses a protocol its compositor does not serve.

It reads the synchronizers of the mail of its user, `flavors.(flavor).applications.mail.synchronization`,
as `mail.synchronization`, for the mailbox directory and the announcement of each.
