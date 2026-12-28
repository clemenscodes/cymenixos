# D-Bus

The adapter `dbus` of the port `flavors.(flavor).services.message_bus`: `dbus-daemon` as the bus of
the system on `/run/dbus/system_bus_socket`, running as the account `messagebus`, which reads the
policies and the services of every provider it receives and of itself from
`/etc/dbus-1/system.conf`. For every account an access it receives names, its configuration states a
policy of that account that allows every message of those accesses, each to its destination and,
where the message names them, to its interface and its member. Its setting `machine_identifier`,
none by default, declares the identifier of the machine, 32 hexadecimal digits in lower case, which
every activation, and so every start, locations in `/etc/machine-id`, so a program that seals its state
with that identifier, such as the login of the launcher of Epic, opens it again after every start of
a root that is erased. Without it, every activation ensures the identifier in `/etc/machine-id`,
state that no switch replaces, which a start of such a root creates anew. The link
`/var/lib/dbus/machine-id` names that file. The bus starts no service itself: its configuration
names no directory of services of the system, so a name that is not yet owned is never activated by
the bus beside the service of the init that owns it, and every service of the bus is a service of
the init that states its dependencies and its readiness.

Every account has its session bus: the adapter offers in the channel `account_services` of the
interface `linux` the service `session_bus`, a `dbus-daemon` that the
services of the account start at its first login and that reads `/etc/dbus-1/session.conf`. That
file is what `session_configuration` builds from the configuration of the session of the package:
it listens at `$XDG_RUNTIME_DIR/bus`, where the account services announce the address of the bus,
and lacks the line that includes `/etc/dbus-1/session.conf`, since that line would include the
file in itself. Every service of the session offered in the channel `bus` is a service file of
`foreign_code/service.service` in one directory, named for its name on the bus with the suffix
`.service`, with that name and the program and the arguments of its invocation, each quoted as a
shell quotes it, as its command, and the configuration of the session names that directory, so the
session bus of every account starts the service on demand. Two providers that state different
services of the same name are the error `offer_collision`, whose `providers` name both, and the
same service from several providers, such as the same center of the notifications of every user, is
one file. A service of the session with an `environment` is an error, since a service file of D-Bus
states none. Its programs, `dbus-daemon`, `dbus-run-session` and `dbus-send` among them, appear
below `/usr/bin`, so a session without account services still starts its own bus.

The service of the bus is ready once the bus answers: its readiness is a probe that asks the bus
for its identifier with `dbus-send`, so a service that depends on the bus starts only once the bus
listens, also where a socket a crashed bus left behind still exists. The adapter offers its service
and `bus-name-presence` as `probes.bus_name` in the channel `services`, the probe of every service whose readiness is a bus name:
the program fails at once while the socket of the bus of the system does not exist, since the bus
does not run yet, and otherwise asks the bus through `NameHasOwner` whether the name its last
argument states has an owner, and succeeds only then, so the init finds the service not ready
instead of an error, and every error of the question itself still reaches the console.

Its interface states the session bus of every account in `session`: `dbus-update-activation-environment`
of its package with `--all` as the `activation`, `bus` as its `socket` below the runtime directory
of the account, `DBUS_SESSION_BUS_ADDRESS` as its one variable, `unix:path=${XDG_RUNTIME_DIR}/bus`,
and `private-session-bus` as its `private_bus`. That program takes the packages whose services of
the session it starts on demand, then `--` and the command, and runs the command through
`dbus-run-session` inside a bus of its own, configured by `foreign_code/private_bus.conf` to listen
below `/tmp`, since the runtime directory of an account does not exist yet while the machine
starts, with the directory `share` of every package as `XDG_DATA_DIRS`, where the bus finds their
services. Its daemon starts through `private-bus-daemon` with `--syslog-only`, so the start of a
service of such a bus reaches the system log alone and never the output of its caller. A command
without `--` before it is an error.

Its texts in the format of D-Bus are in `foreign_code` beside this file: `system.conf`, the
configuration of the bus of the system, filled with its socket and its configuration,
`private_bus.conf`, the configuration of a private session bus,
`service.service`, the service file of one service of the session,
`directories.conf`, the directories of the policies of one package, `policy.conf`, the
policy of one account, `message.conf`, one message it allows, and `attribute.conf`, one attribute
of that message.

The service names the configuration by its path in `/etc`, never by its path in the store, so a
generation that changes a policy, such as a grant of the authorization, leaves the service as it
is and a switch never restarts the bus, which every service of the bus would lose. The program
`bus-reload` in the phase `preparation` asks the running bus through `ReloadConfig` to read its
configuration anew once the activation written it, before any program of a later phase, such as the
profiles of NetworkManager, calls a service of the bus; at a start, before the bus runs, its socket
does not exist and the program does nothing.

It reads the providers, the accesses and the services of the session the selected adapters offer in
the channel `bus` of the interface `linux`. It offers
its programs, its configuration, its account and its invocations in the channel `root`: the directory of the bus and the reload in
the phase `preparation`, the machine identifier in the phase `transition`.
