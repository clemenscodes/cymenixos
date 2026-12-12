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
  service of the notifications, so the port `flavors.(flavor).session.desktop.notifications` reads
  the interface of every panel, and a center of the notifications beside a panel that serves them
  is an error of the evaluation, never a race of the session bus over who takes the name first.
- `tray`, `presence` where the panel hosts the icons of the status notifier of applications and
  `absence` where it does not, so an applet shows its icon only where a panel hosts it.

Every panel reads the actions of the login of its flavor, `flavors.(flavor).session.login`, where
the flavor has one, so the menu of power locks, logs out, suspends, hibernates, restarts and shuts
down through the programs of the login alone. It reads the theme, the icons, the cursor and the
fonts of text, of code and of symbols of the appearance of its user, the region of its user,
`flavors.(flavor).region`, for the formats of the clock and the date, the sound server of its
user, `flavors.(flavor).session.audio`, for the mixer, and the synchronization and the clients of
the mail of its user, so a click opens the default client of the mail. It reads the dictation of
its user, `flavors.(flavor).applications.dictation`, for the command that follows its state, and
the graphics, the keyboards and the lighting of the hardware of its flavor for the commands of
their load, their profiles and their lights. It reads each only where the flavor has it, so a
panel shows a part only where there is one.

The settings of the port are what every panel needs, and every default is neutral: the default of
the program itself, or nothing, never the choice of a person. A person or a machine declares the
rest.

- `appearance` is the exception of the appearance of `core.appearance` for the panels alone, and
  `region` the exception of the region of `core.region`; each states a value that wins over the
  port, or `presence = "absence"`, so the panels decline the theme, a font, the cursor or the
  region of the person.
- `chords` are the desktop chords that open the parts of a panel: `launcher`, `power_menu`,
  `notification_center` and `emoji_picker`, each none by default, so a panel binds no key the
  person did not declare.
- `night_light` has the `chords` of the night light, `brightness` and `temperature` each with
  its `increase` and `decrease`, which repeat while the key is down, and `warmth`, `display` and
  `reset`, each none by default. Its `temperature` is the range of the warm light in Kelvin,
  `minimum` and `maximum`, the `warmth` the warm light starts with and the `step`, by default
  1000, 20000, 6000 and 100; its `brightness.step` is a percent, 1 by default.
- `power_menu.lock` is none by default, so the menu suspends and hibernates at once; where it
  states a `delay`, a duration, the menu locks first and waits that long.
- `battery.device` names the battery below `/sys/class/power_supply`, a value of the hardware,
  none by default, so a panel shows no battery; `battery.levels` has the percents `warning` and
  `danger` at which it warns, none by default.
- `temperature.sensor` names a device below `/sys/devices` whose sensors of the temperature a
  panel shows first and core by core, a value of the hardware, and `temperature.danger` the
  degrees Celsius at which it warns, each none by default.
- `power_supply.sensor` names the sensor of the power supply among the sensors of the kernel,
  such as `corsairpsu`, a value of the hardware, none by default.
- `clock` has the formats of Qt for the `time` and the `date`, none by default, so a panel shows
  the hour cycle and the formats of the time of the region, or of its process where the person
  has no region.
- `mail.client`, `audio.mixer` and `graphics_load.monitor` are the commands a click on the mail,
  on the sound and on the load of the graphics starts, none by default, so a click starts the
  default client of the mail and the mixer of the sound server; a stated command wins over them.
- `taskbar.exclusions` lists the application identifiers the taskbar hides, none by default.
- `notifications` is the presentation of the notifications of `src/core/desktop`, the same
  structure the port of the notifications states, for a panel that serves them itself: their
  `position`, `expiry`, `popup` and `transition`, each with the default of that structure.
