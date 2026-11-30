# D-Bus

The adapter `dbus` of the port `flavors.(flavor).services.message_bus`: `dbus-daemon` as the bus of
the system on `/run/dbus/system_bus_socket`, running as the account `messagebus`, which reads the
policies and the services of every provider it receives and of itself. For every account an access
it receives names, its configuration states a policy of that account that allows every message of
those accesses, each to its destination and, where the message names them, to its interface and
its member. Every activation ensures
the identifier of the machine in `/etc/machine-id`, state that no switch replaces, which the link
`/var/lib/dbus/machine-id` names. The bus starts no service itself; every service of the bus is a
service of the init.

Every account has its session bus: the adapter hands the port
`flavors.(flavor).session.account_services` the service `session_bus`, a `dbus-daemon` that the
services of the account start at its first login and that reads `/etc/dbus-1/session.conf`. That
file is what `session_configuration` builds from the configuration of the session of the package:
it listens at `$XDG_RUNTIME_DIR/bus`, where the account services announce the address of the bus,
and lacks the line that includes `/etc/dbus-1/session.conf`, since that line would include the
file in itself. Its programs, `dbus-daemon`, `dbus-run-session` and `dbus-send` among them, appear
below `/usr/bin`, so a session without account services still starts its own bus.
