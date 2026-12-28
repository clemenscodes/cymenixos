# RealtimeKit

The adapter `rtkit` of the port `flavors.(flavor).security.realtime_priority`: the daemon of
RealtimeKit as a service of the init. A thread requests its realtime priority from the daemon over
the bus of the system, and the daemon grants it up to the `ceiling` of the port, while it runs one
priority above the ceiling itself, so its watchdog demotes every such thread once the machine
starves. It refuses a thread whose limit of realtime time exceeds the `time_bound` of the port.
Its interface is the ceiling and the time bound of its node.

The daemon queries the authorization of the flavor about every request and refuses each one that no
authorization allows, so the adapter offers its package in the channel `authorization` of the
interface `linux` as a provider whose actions the authorization knows.
Its policy retains its defaults, which admit only a process of a local session. The adapter realizes
`realtime_scheduling.use` for the authorization through the actions `acquire-real-time` and
`acquire-high-priority` of RealtimeKit, and the authorization allows them to every account with
that grant,
whatever its session, so the pipewire of an account, which the account services start outside every session of
the login, receives its realtime scheduling through that grant alone. rtkit depends on no port, so the sound of
an account, which needs the realtime priority through the sound server, comes before the
authorization and states the needs of its account to it. Its package is also a program of the
generation, so its actions appear in `/usr/share/polkit-1/actions`. It offers its package in the
channel `bus`, its service in the channel `services`, and its account `rtkit`, as which it runs once
it drops its privileges, in the channel `root`. It logs to its standard error as well, so
its messages reach the log of its service.

A ceiling below 1 or above 98, which leaves the daemon no priority above it, and a time bound
shorter than one millisecond are errors of the evaluation.

Its service depends on the services of the bus of the system, by the value of the port
`flavors.(flavor).services.message_bus`, so the init starts the daemon only once the bus is ready
and its first start reaches the bus, without a restart of its service and without naming the
adapter of the bus. It requires a selected reader of its channels `bus` and `authorization`, so a
flavor with rtkit and without a message bus is an error at
`flavors.<flavor>.security.realtime_priority.adapters.rtkit.realization.bus`, and one without an
authorization an error at its `realization.authorization`.
