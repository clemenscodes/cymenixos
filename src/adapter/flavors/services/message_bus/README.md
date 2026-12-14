# Message bus

The port `flavors.(flavor).services.message_bus`: the bus of the system and the session bus of
every account. Its adapter reads from the channel `bus` of the interface `linux` the `providers`,
the packages whose policies and services the bus of the system reads, the `access` the
authorization grants, the accounts that may send the messages it names, and in `session.services`
the services of the session bus, each by the `name` it owns on the bus, such as
`org.freedesktop.Notifications`, and the `invocation` that starts it, the program with its
arguments, so the session bus starts that service where a message reaches its name and nobody owns
it yet. An adapter that brings a service of the session, such as a center of the notifications,
offers it in the channel `bus` and never places a file of the bus itself. The bus loses no offer:
every adapter that offers in the channel `bus` requires it, so a policy, a service, an access or a
service of the session offered in a flavor without a bus is an error at `<node>.realization.bus`
of its provider, and every program that needs a bus requires one through what it offers. A
provider never depends on the port as well, since a dependency on the adapter that reads its offer
is a cycle.

Its interface states the session bus of every account in `session`, so no other adapter knows a
program, a variable or a socket of the bus: its `activation`, the invocation that hands every
variable of the session it runs in to the activation of the session bus, so a desktop hands its
display to the bus through the port and never through the package of its adapter; its `socket`,
the path of the socket of the session bus below the runtime directory of the account; its
`variables`, every variable of the environment that names the session bus to its clients, each
value with `${XDG_RUNTIME_DIR}` in place of the runtime directory of the account; and its
`private_bus`, the invocation that runs a command inside a private session bus of its own, which
starts the services of the session of the packages it receives as its first arguments on demand,
followed by `--` and the command, so an adapter that writes a setting through the bus while no
session runs, such as the toolkit GTK into dconf, reaches the bus through this port.

A service of the init whose daemon owns a name on the bus of the system states the readiness of
the variant `bus_name` with that name, and the adapter of the bus hands the init the probe of such
a name in `probes.bus_name`, so no provider builds a probe of the bus itself; a provider cannot
read the interface of the bus, since a provider that depends on the adapter that reads its offer
is a cycle.
