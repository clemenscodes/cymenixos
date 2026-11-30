# Firewall

The port `flavors.(flavor).network.protection.firewall`, an `Option`: which traffic reaches the
flavor. It receives `openings` from every adapter that listens, and its setting `openings` adds the
openings of the flavor itself, each a protocol, `tcp` or `udp`, a port, and the `interface` whose
input it admits, none by default, which admits the input of every interface. An interface such as
`virbr0` admits the input of that interface alone, and a trailing `*`, such as `podman*`, the
input of every interface whose name begins with the text before it, so a bridge of guests or
containers receives addresses and names from the machine while no other network reaches those
ports. An interface beyond the name of an interface is refused. Its setting
`connection_tracking` is `strictness`, unless it is `tolerance`, which tolerates packets out of
the window of a connection, as retransmissions on a lossy link are.
