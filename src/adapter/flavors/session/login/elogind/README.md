# Elogind

The adapter `elogind` of the port `flavors.(flavor).session.login`: the daemon of elogind, which
starts once the bus runs and is ready once it owns `org.freedesktop.login1`, a readiness of the
variant `bus_name` that the init checks with the probe of the bus, and which knows every
session and its seat, gives an active session its devices, and creates the runtime
directory of an account. It offers its realization in the channels `services`, `bus`, `devices`,
`authentication`, `authorization`, `root` and `login` of the interface linux, the last with its
device marker `uaccess` and the creation of the runtime directories: its policy for the bus, its
rules for the device manager, the registration of every login session with it as a participant of
the kind `session_registration`, which offers `pam_elogind` of its package as its module of the
interface `pam`, for the stack of authentication, its actions for the authorization together with
the realizations of the grants of `power`: `suspend`, `hibernate`, `reboot` and `power_off`, each
realized by its own action of `org.freedesktop.login1` and the one of the same name with
`-multiple-sessions`, so the authorization knows no action of the login, `loginctl`
as a program of the root, and reads the control groups that the root mounts. The
package of the platform, its default, calls `halt`, `poweroff` and `reboot` at `/usr/bin` and
retains the state of its seats, sessions, users and inhibitors below `/run/elogind`.

It manages the seats of the flavor itself, so its interface states `seats = "management"`, and a
flavor with elogind has no port `flavors.(flavor).session.seat`.

It offers the logins at the consoles its setting `terminals` names, `tty1` by default, through
`agetty` of util-linux, a tool of
its own: a service for every terminal, of the type `vt100` for a serial terminal and `linux` for
every other, whose login is `login` of shadow, authenticated through the service `login` of the
purpose `console_login`, which accepts an empty password and records every login.

Its interface states the actions of a session, `lock`, `logout`, `suspension`, `hibernation`,
`shutdown` and `restart`, each a program in the store that hands over to `loginctl`:
`lock-session` for the session of its caller, `terminate-user` for every session of its caller,
`suspend`, `hibernate`, `poweroff` and `reboot`. The device marker `uaccess` it offers in the channel
`login` is the tag its rules turn into access of the active session to the device, and its cardinality
names the program
`active-account`, which requests the active session from `loginctl`
of the seat `seat0` and prints the name of its account, or nothing where the seat has no active
session. It offers the manager of
devices its rules of power switches and seats, never the rules of elogind that mark devices on
their own, so a device reaches the active session only where a grant of the authorization
binds it to presence.

The `actions` of the port, or their defaults where the port states none, name what happens when
the lid closes, when it closes while the machine is at a dock, when the power, suspension,
hibernation or reboot key is pressed, and once every session has been idle for the delay of the
idle action, which `/etc/elogind/logind.conf.d/machine.conf` states, since elogind reads its main
file from its package and every file of that directory after it.

Its setting `package` is the elogind it runs. Its daemon, its
programs of the actions, its program of the presence, its rules and its policies all come from
that package.

The service of every terminal and the service `login` of the authentication are the terminal login
family `terminal` beside it, `cymenixos.tree.families."flavors/session/login/terminal"`,
which `agetty` runs as well.

For the check of a machine, it offers in the channel `probes` the probe `terminal_session`, which
passes where a session of elogind runs on tty1, and the probe `login_state`, which passes
where `/run/elogind/sessions` exists and `/run/systemd` does not.
