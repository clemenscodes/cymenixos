# Greetd

The adapter `greetd` of the port `flavors.(flavor).display.manager`: greetd on its virtual
`terminal`, 1 by default, which greets as the account `greeter` and authenticates through the
service `greetd`. Its `greeting_command`, none by default, is the command of the greeter; without
one, greetd greets with `tuigreet`, which lists the sessions below `/usr/share/wayland-sessions`.
The `clock` of its `greeter` is false by default, as tuigreet has by itself, or true,
where tuigreet shows the date and the time, in the format of the clock of the region of the port,
through `core.concern` with the exception `region` of the port: the `date` pattern of the region
and its `time` pattern, or the time of its `hour_cycle`, `%I:%M %p` for `twelve_hour_cycle` and
`%H:%M` for `twenty_four_hour_cycle`, joined by a space as `--time-format`; without a region, or
where the region states no pattern and no cycle, tuigreet retains its own format. Where the `memory` of the port is true for
the `account` or for the `session`, tuigreet selects the last account or its last session again at
the next greeting; without it, tuigreet retains no memory, as by itself. In every activation, at a
start as at a switch, greetd creates `/var/cache/tuigreet` for the greeter, where tuigreet retains
that memory.

Where the port states an `automatic_login`, greetd starts the `command` of the `start` of the
session of the flavor its `session` names for its `account` once without a greeting, as its
initial session; a name no session of the flavor has is an error at `automatic_login.session`, and
greetd then starts no initial session. It starts its initial session once alone,
so a `repetition` of true is an error at `automatic_login.repetition`. Where its flavor
has a seat, `flavors.(flavor).session.seat`, its service starts only once the service of the seat is
ready, so no session starts before the manager of its devices, and where its flavor has a login, its
service starts only once the services of the login are ready, so the stack of authentication
registers the session with a login that responds.

It offers its realization in the channels `services`, `authentication` and `root` of the interface
linux: its service, the authentication service `greetd` for the purpose `display_login`, and the
account `greeter` with the invocation of the transition that creates the cache of tuigreet.

For the check of a machine, it offers in the channel `probes` the probe `greeter_session` of the
family `greeter_probe`, for the sessions it reads.
