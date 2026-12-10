# Desktop

The port `flavors.(flavor).session.desktop`: the graphical session of a person, such as Hyprland.
Its roles live below it: the `panel`, which brings the launcher of applications, the
`notifications`, the `authentication` agent, which asks the person for a password where polkit
requests one, the `lock` with its screen and its idle timer, and the `capture` of the screen with
its screenshots, its recording and its colors.

A desktop needs the keyboard of its user, the concern `flavors.(flavor).input.keyboard`, and the
directories of the person, `flavors.(flavor).applications.files.directories`, such as the
directory of its wallpapers, so a flavor that does not serve one is an error that names both
sides. It also needs a grant of its user, `graphics.use`: every adapter of the desktop states this
need of its account to `flavors.(flavor).security.authorization` as a contribution, so the
authorization refuses a user whose grants lack it with an error that names the user, the desktop
and the grant, and since the authorization loses no contribution, a flavor with a desktop and
without an authorization is an error as well. It names no dependency on the authorization nor on
the bus of the system, `flavors.(flavor).services.message_bus`, since the authorization reaches
the bus before the desktop reaches the authorization: the bus loses no contribution either, so the
authorization and the login of the desktop require it through what they hand it. It reads the
interface of its lock screen, `lock.screen`, the pointer of its user, and the theme and the cursor
of the appearance, `flavors.(flavor).appearance.theme` and `flavors.(flavor).appearance.cursor`,
each where the flavor has one. It names no dependency on
`flavors.(flavor).session.account_services`, which reads the homes of every user and would form a
cycle with it: the services of its roles reach that port through the home of their user.

Its settings state what a person decides about the session, whatever program fills it: the
`key_bindings`, each with its `chord`, the `modifiers` and the `key`, its `command`, its
`repetition`, `single_activation` or `repeated_activation` while the key is down, and its
`validity`, `lock_exclusion` or `lock_inclusion`, where `lock_inclusion` keeps it active while the
screen is locked; the `start_commands`, which run once the session has started; the `lid`,
whose `display` names the connector of the display in the lid of a laptop, such as `eDP-1`, or
none; and the `wallpapers`, a collection of pictures, such as a package of them, that the desktop
shows beside the directory `wallpapers` of the directories of the person, or none.

It receives `key_bindings` and `start_commands` of the same form from its roles, so the
screenshots, the panel and the recording bind their keys through the port alone, and a role whose
program must run inside the session itself, such as the authentication agent, which polkit admits
only from a process of the session it registers for, starts it through the port alone. Its setting `appearance` is the exception of the
appearance of `src/core/appearance`, which wins over the theme and the cursor of the appearance of
its user.

The desktop is a role of an account, and so is every port below it: its node in a flavor is the
value of the machine for every user, and `preferences.(user).session.desktop` states the choice of
one user, such as `preferences.alice.session.desktop.adapter`. Every adapter of the desktop and of
its roles places the files and the programs of its user in the home of that user, through the port
`preferences.(user)`.

Its interface states the `application` of `src/core/applications`, so a port of the machine that
lists the desktops of every user, such as a greeter, reads the `command` that starts the session
of a user and its `desktop_entry`, and the `display_protocol` of the session, `wayland` or `x11`,
which the toolkits and the browsers of its user read to choose the protocol their programs draw
with.
