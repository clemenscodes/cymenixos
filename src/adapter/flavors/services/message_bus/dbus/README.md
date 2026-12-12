# D-Bus

The adapter `dbus` of the port `flavors.(flavor).services.message_bus`: `dbus-daemon` as the bus of
the system on `/run/dbus/system_bus_socket`, running as the account `messagebus`, which reads the
policies and the services of every provider it receives and of itself from
`/etc/dbus-1/system.conf`. For every account an access it receives names, its configuration states a
policy of that account that allows every message of those accesses, each to its destination and,
where the message names them, to its interface and its member. Its setting `machine_identifier`,
none by default, declares the identifier of the machine, 32 hexadecimal digits in lower case, which
every activation, and so every start, places in `/etc/machine-id`, so a program that seals its state
with that identifier, such as the login of the launcher of Epic, opens it again after every start of
a root that is erased. Without it, every activation ensures the identifier in `/etc/machine-id`,
state that no switch replaces, which a start of such a root creates anew. The link
`/var/lib/dbus/machine-id` names that file. The bus starts no service itself: its configuration
names no directory of services of the system, so a name that is not yet owned is never activated by
the bus beside the service of the init that owns it, and every service of the bus is a service of
the init that states its dependencies and its readiness.

Every account has its session bus: the adapter hands the port
`flavors.(flavor).session.account_services` the service `session_bus`, a `dbus-daemon` that the
services of the account start at its first login and that reads `/etc/dbus-1/session.conf`. That
file is what `session_configuration` builds from the configuration of the session of the package:
it listens at `$XDG_RUNTIME_DIR/bus`, where the account services announce the address of the bus,
and lacks the line that includes `/etc/dbus-1/session.conf`, since that line would include the
file in itself. Its programs, `dbus-daemon`, `dbus-run-session` and `dbus-send` among them, appear
below `/usr/bin`, so a session without account services still starts its own bus.

The service of the bus is ready once the bus answers: its readiness is a probe that asks the bus
for its identifier with `dbus-send`, so a service that depends on the bus starts only once the bus
listens, also where a socket a crashed bus left behind still exists. Its interface states
`dbus-update-activation-environment` of its package with `--all` as the `activation`.

Its texts in the format of D-Bus are in `foreign_code` beside this file: `system.conf`, the
configuration of the bus of the system, filled with its socket and its configuration,
`directories.conf`, the directories of the policies of one package, `policy.conf`, the
policy of one account, `message.conf`, one message it allows, and `attribute.conf`, one attribute
of that message.

The service names the configuration by its path in `/etc`, never by its path in the store, so a
generation that changes a policy, such as a grant of the authorization, leaves the service as it
is and a switch never restarts the bus, which every service of the bus would lose. The step
`bus_reload` of every transition asks the running bus through `ReloadConfig` to read its
configuration anew once the activation placed it; at a start, before the bus runs, its socket does
not exist and the step does nothing.
