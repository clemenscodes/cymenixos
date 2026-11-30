# RealtimeKit

The adapter `rtkit` of the port `flavors.(flavor).security.realtime_priority`: the daemon of
RealtimeKit as a service of the init. A thread requests its realtime priority from the daemon over
the bus of the system, and the daemon grants it up to the `ceiling` of the port, while it runs one
priority above the ceiling itself, so its watchdog demotes every such thread once the machine
starves. It refuses a thread whose limit of realtime time exceeds the `time_bound` of the port.
Its interface is the ceiling and the time bound of its node.

The daemon asks the authorization of the flavor about every request and refuses each one that no
authorization answers, so the adapter hands its package to the port
`flavors.(flavor).security.authorization` as a provider whose actions, which grant a process of a
local session its priority, the authorization knows. That port loses no contribution, so a flavor
with rtkit and without an authorization is an error, and rtkit depends on no port, so the sound of
a person, which needs the realtime priority through the sound server, comes before the
authorization and states the needs of its account to it. Its package is also a program of the
generation, so its actions appear in `/usr/share/polkit-1/actions`. The bus receives its policy, and the hierarchy its account
`rtkit`, as which it runs once it drops its privileges. It logs to its standard error as well, so
its messages reach the log of its service.

A ceiling below 1 or above 98, which leaves the daemon no priority above it, and a time bound
shorter than one millisecond are errors of the evaluation.
