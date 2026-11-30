# Turnstile

The adapter `turnstile` of the port `flavors.(flavor).session.account_services`: the daemon
`turnstiled` with its backend for runit. The init of the flavor supervises the daemon, and the
stack of authentication, the port `flavors.(flavor).security.authentication.stack`, receives a
participant of the kind `account_services`, which joins every session that the service `greetd`
or any other service of authentication opens, after the registration with the login of the
machine. While an account has a session, turnstile runs a
`runsvdir` for it, over the directory `$XDG_RUNTIME_DIR/service`.

The services of every account are the services of the login, `services.login`, that the
adapters of the machine contribute to the port, each a name and an invocation, such as the
session bus that the message bus contributes at `$XDG_RUNTIME_DIR/bus`, whose address turnstile
exports as `DBUS_SESSION_BUS_ADDRESS`. Turnstile knows no message bus. The hierarchy has a directory for every such service below
`/etc/turnstile/service`, whose `run` is a plan that hands off to the invocation. The services of
one user are those its roles name in the `session.services` of its home, which turnstile reads
from the homes of every user of its flavor: they live the same way below
`/etc/turnstile/account/<user>`, which exists only for a user whose roles name any, so where the
roles of alice name the agent of her keys and those of bob name none, alice runs it and bob never
does. An account may also keep
services of its own, each a directory with `run` at `$HOME/.config/service/<name>`. The file
`/etc/turnstile/backend/runit.conf`, which the backend reads from the directory `backend` of the
configuration of turnstile, builds the directory of the session from all three, those of the
machine, those below the directory of `$USER` and those of the home, in that order: a link to the
`run` of every service and a link `supervise` into the runtime directory, so the store stays read
only. A later service replaces an earlier one of the same name. The port depends on the login of the
flavor: where its interface states that the login creates the runtime directories, as elogind
does, turnstile leaves them to it (`manage_rundir = no`); otherwise, and without a login,
turnstile creates `/run/user/<uid>` itself (`manage_rundir = yes`). No account lingers after its
last session.

A session service, one of the services of the graphical session, `services.graphical_session`,
that the adapters of the machine or the roles of the user contribute, or a directory of the
account with the marker file `session` beside its `run`, is down at the start. The program
`graphical-session-services` at `platform.paths.graphical_session_program`, which the desktop session of the account runs once it has started,
writes the variables of the session into the directory `env` of every session service and starts
it, so the session services run in the environment of the graphical session.

The daemon opens the session of every account it serves through the service `turnstiled`, which
the settings of its participant name as its `daemon_service`, and the stack gives that service a
stack of its own. Every service of an account runs with the variables of its sessions: the
session of the daemon has the variables of the machine and its limits, which the stack gives it,
and `runit.conf` reads `$HOME/.profile`, which states the variables the account sets for itself,
such as directories in `PATH` and `XDG_DATA_DIRS`, before it starts the services. The backend of
runit needs the program `pause`, a plan that hands off to `sleep infinity`, and the programs `sv`
and `runsvdir` of runit. Its actions `ready` and `stop` find them through the `PATH` of the
daemon, and its action `run`, whose session starts from the `PATH` of `/etc/profile`, finds them
in `/usr/bin`, since turnstile places runit and its pause among the programs of the hierarchy.
