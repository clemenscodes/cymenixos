# Elogind

The adapter `elogind` of the port `flavors.(flavor).session.login`: the daemon of elogind, which
knows every session and its seat, gives an active session its devices, and creates the runtime
directory of an account. It contributes its policy to the bus, its rules to the device manager,
the registration of every login session with it as a participant of the kind
`session_registration` to the stack of authentication, its actions to the authorization, `loginctl`
as a program of the hierarchy, and reads the control groups that the hierarchy mounts. The
package is the one of the platform, which calls `halt`, `poweroff` and `reboot` at `/usr/bin`.

It offers the logins at the consoles its `terminals` name through `agetty` of util-linux, a tool of
its own: a service for every terminal, of the type `vt100` for a serial terminal and `linux` for
every other, whose login is `login` of shadow, authenticated through the service `login`, which
accepts an empty password and records every login.

Its interface states the actions of a session, `lock`, `suspension`, `shutdown` and `restart`,
each a program in the store that hands over to `loginctl`: `lock-session` for the session of its
caller, `suspend`, `poweroff` and `reboot`. Its presence names the device marker `uaccess`, the
tag its rules turn into access of the active session to the device. It hands the manager of
devices its rules of power switches and seats, never the rules of elogind that mark devices on
their own, so a device reaches the active session only where a grant of the authorization
binds it to presence.

Its `actions` name what happens when the lid closes, `lid_switch.machine`, `suspension` by default,
when it closes while the machine is at a dock, `lid_switch.dock`, `inaction` by default, and when
the power key is pressed, its `power_key`, `power_off` by default, each one of `inaction`,
`power_off`, `reboot`, `halt`, `suspension`, `hibernation`, `hybrid_sleep`,
`suspension_then_hibernation` and `lock`, which
`/etc/elogind/logind.conf.d/machine.conf` states, since elogind reads its main file from its
package and every file of that directory after it.

The service of every terminal and the service `login` of the authentication are the terminal login
of the platform, `platform.terminal_login`, which `agetty` runs as well.
