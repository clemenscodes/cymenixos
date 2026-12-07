# Runit

The adapter `runit` of the port `flavors.(flavor).session.account_services`: while an account has
a session, a `runsvdir` of runit runs as that account over the directory
`$XDG_RUNTIME_DIR/service`.

Where the interface of the login of the flavor states that the login creates the runtime
directories, as elogind does, every account of the preferences of the flavor has a service of the
init, `account_services_<user>`, with a log of the same name, which runs the program
`account-supervision`. It waits until the runtime directory of the account, `/run/user/<uid>`,
exists and belongs to the account, which the login creates at the first session of the account:
elogind first makes the directory as root and then mounts a file system of its own on it that
belongs to the account, and a service started in between would run in the directory the mount
then hides. It then runs the program
`account-session` as the account through `setpriv`, with its runtime directory, the variables of
`/etc/environment`, of `/etc/profile` and of `$HOME/.profile`, the programs of its own behind the `PATH` they set, and
the address of its bus in `DBUS_SESSION_BUS_ADDRESS`. That program builds the directory of the services, starts the
`runsvdir` and checks every second that the runtime directory is still the same one; once the
login removed it at the last logout of the account, or made a new one, it stops every service and
waits up to ten seconds for each, killing what still runs, so no process of an earlier service
competes with the next one for its supervision or, as a session bus does at its end, removes the
socket of its successor, then sends the `runsvdir` its `HUP` and ends, so runit starts the supervision again,
which waits for the next session. A restart of the supervision, as a switch that changes it does,
ends the services of the account the same way and starts them at once again, since the runtime
directory still exists, so no switch leaves an account that is logged in without its services. Where the flavor has a bus, every login session names the session bus of its account, as
turnstile named it: the stack of authentication receives a participant of the kind
`session_environment`, whose file sets `DBUS_SESSION_BUS_ADDRESS` to `$XDG_RUNTIME_DIR/bus` after
the registration with the login has set `XDG_RUNTIME_DIR`. A client of D-Bus that starts before
the bus listens therefore fails to connect and tries again, instead of starting a bus of its own
through `dbus-launch --autolaunch`, which would take the socket of the session bus. No
daemon tracks the sessions, and no state of the sessions lives anywhere but in the runtime
directories the login keeps.

Where the login creates no runtime directory, as agetty, or the flavor has no login, the daemon
`turnstiled` of turnstile tracks the sessions instead, with its backend for runit: the init
supervises the daemon, and the stack of authentication, the port
`flavors.(flavor).security.authentication.stack`, receives a participant of the kind
`account_services`, which joins every session that the service `greetd` or any other service of
authentication opens, after the registration with the login of the machine. Turnstile creates
`/run/user/<uid>` itself (`manage_rundir = yes`) and runs the `runsvdir` of an account while the
account has a session. A restart of `turnstiled` ends the services of every account that is logged
in until its next login, since the daemon learns of a session only when it opens.

The services of every account are the services of the login, `services.login`, that the
adapters of the machine contribute to the port, each a name and an invocation, such as the
session bus that the message bus contributes at `$XDG_RUNTIME_DIR/bus`, whose address the adapter
exports as `DBUS_SESSION_BUS_ADDRESS`. The adapter knows no message bus. The hierarchy has a
directory for every such service below `/etc/account-services/machine`, whose `run` is a plan that
hands off to the invocation. The services of one user are those its roles name in the
`session.services` of its home, which the adapter reads
from the homes of every user of its flavor: they live the same way below
`/etc/account-services/account/<user>`, which exists only for a user whose roles name any, so where the
roles of alice name the agent of her keys and those of bob name none, alice runs it and bob never
does. The interface names the same directory of every user, with or without services, as
`service_directories`, so the generation of the home of every user links it as `services`, and a
home an account builds and switches to itself links the services of its own roles. An account
may also keep
services of its own, each a directory with `run` at `$HOME/.config/service/<name>`. The program
`account-services`, which `account-session` runs, or the file `/etc/turnstile/backend/runit.conf`
where turnstile runs, builds the directory of the session from all three, those of the
machine, those of the account and those of the home, in that order, where the services of the
account are those of the generation of the home the account runs now, at
`paths.home_services` of the platform, and those below `/etc/account-services/account/<user>` only
while no generation of a home is placed for the account yet, such as before its first activation:
a link to the
`run` of every service, a link to its `finish` where it has one, and a link `supervise` into the
runtime directory, so the store stays read only. Every service of the machine and of the home has
a `finish` that waits five seconds before runit restarts a service that exited with an error, so a
service that cannot start, such as a mount without the network, never restarts every second; a
service that a signal ended, such as one that `sv force-restart` stops, starts again at once; a
switch restarts a changed service with `sv force-restart`, which kills a service that still runs
after ten seconds. Every service starts in the home of its account, as the database of accounts
names it, through
`account-home-entry`, never in its
directory below the runtime directory, which is new at every login: a program the
service starts later, such as a terminal the panel opens, would else inherit a working directory
that no longer exists. A session service reads the directory `env` beside its `run` through
`chpst` first, while it still runs in that directory, and only then enters the home. A later
service replaces an earlier one of the same name. No account lingers after its last session.

A session service, one of the services of the graphical session, `services.graphical_session`,
that the adapters of the machine or the roles of the user contribute, or a directory of the
account with the marker file `session` beside its `run`, lives in its own directory,
`$XDG_RUNTIME_DIR/session_service`, which the `runsvdir` of the account never reads. The program
`graphical-session-services`, which the adapter hands to the hierarchy as its graphical session
program and which the desktop session of the account runs through the path of the platform once it
has started, waits where the flavor has a bus until the socket of the bus of the account exists,
names it in `DBUS_SESSION_BUS_ADDRESS`, since the desktop may have started before the bus and
without its address, runs the plan `bus-activation`, which hands off to the `activation` of the interface
of the bus where the flavor has one, so the adapter knows no program of the bus, then writes the
variables of the session into the directory `env` of every session service and runs a `runsvdir`
of its own over that directory. Since the desktop starts the program, that `runsvdir` and every
session service belong to the session of the login, as elogind knows it, so a service such as the
watcher of idleness finds its session and takes an inhibitor of the sleep. Once the socket of the
display of the session is gone, the program sends that `runsvdir` its `HUP`, which ends every
session service. While the display runs, the program checks every second whether the socket of the
bus is a new one, as after a switch that restarts the service `session_bus`, and then runs the
plan `bus-activation` again, so a bus that started anew knows the variables of the session, such as
`WAYLAND_DISPLAY`, and every program it starts, such as the prompter of gcr behind
`pinentry-gnome3`, finds the display; where that plan fails, it tries again a second later; a later session first ends a `runsvdir` of an earlier one that still runs, whose
process it names in `$XDG_RUNTIME_DIR/session_supervisor`.

Where turnstile runs, the daemon opens the session of every account it serves through the service
`turnstiled`, which
the settings of its participant name as its `daemon_service`, and the stack gives that service a
stack of its own. Every service of an account runs with the variables of its sessions: the
session of the daemon has the variables of the machine and its limits, which the stack gives it,
and `runit.conf` reads `$HOME/.profile`, which states the variables the account sets for itself,
such as directories in `PATH` and `XDG_DATA_DIRS`, before it starts the services. The backend of
runit needs the program `pause`, a script that runs `sleep infinity` and no plan, so a new program
`cymenixos` leaves the service `turnstiled` as it is, since its restart would end the services of
every account that is logged in, and the programs `sv`
and `runsvdir` of runit. Its actions `ready` and `stop` find them through the `PATH` of the
daemon, and its action `run`, whose session starts from the `PATH` of `/etc/profile`, finds them
in `/usr/bin`, since turnstile places runit and its pause among the programs of the hierarchy.

The adapter starts every service of an account once it runs and orders none after another, so a
service of an account, of the machine or of a user, that states dependencies, a readiness other
than `execution` or a log, which the adapter keeps for none, is an error of the adapter at that
service, never a service started in silence.

The same program keeps a running session in step with the generation. After the step `home_<user>`
of every transition, the step `account_services_<user>` runs it as that user, where the user has a
directory of services in its runtime directory, and does nothing where the user has no session, as
during a start. A service the new generation adds is prepared in a hidden directory and renamed
into place, so `runsvdir` starts it whole; a session service it adds receives the environment of
the running graphical session from the `env` of another session service, so the `runsvdir` of the
session starts it, and waits for the next graphical session where none runs; a service changes its
directory where it changes between the login and the graphical session. Every service records the
digest of its `run` without the line of its interpreter and of its `finish` in the file
`revision`, and a running service whose plan changed restarts with the new one where a supervision
runs it, while a new program of the plans alone restarts none, since a plan hands off to the
service and never runs beside it; a service without a `revision` yet, as before the first such
step, records it and runs on. A directory with a `revision` whose
service the generation no longer names is removed, so `runsvdir` stops its service, while a
service of turnstile itself, such as `turnstile-ready`, which has none, stays. A switch
therefore leaves every account with exactly the services of the new generation, without a login.
