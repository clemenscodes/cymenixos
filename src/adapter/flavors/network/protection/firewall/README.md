# Firewall

The port `flavors.(flavor).network.protection.firewall`, an `Option`: which traffic reaches the
flavor. It receives `openings` from every adapter that listens, and its setting `openings` adds the
openings of the flavor itself. An opening is a protocol, `tcp` or `udp`, and either a `port` or a
`range` from its `first` to its `last` port, with the `interface` whose input it admits, none by
default, which admits the input of every interface, and the `sources` it admits, addresses or
networks of version 4 or 6 such as `192.168.178.0/24`, none by default, which admits every source.
An interface such as `virbr0` admits the input of that interface alone, and a trailing `*`, such as
`podman*`, the input of every interface whose name begins with the text before it, so a bridge of
guests or containers receives addresses and names from the machine while no other network reaches
those ports. An interface beyond the name of an interface is refused, and so is an opening with
both a port and a range or with neither, a range whose first port is greater than its last, and a
source beyond an address or a network.

Its setting `connection_tracking` is `strictness`, unless it is `tolerance`, which tolerates
packets out of the window of a connection, as retransmissions on a lossy link are. Its setting
`reverse_path.filter` is `strictness` by default, which drops a packet that would not leave
through the interface it arrived on, or `looseness`, which drops it only where no route reaches
its source at all, as a virtual private network that marks its packets needs, or `absence`, which
filters nothing. Its setting `interfaces.trusted` names the interfaces whose input it accepts
whole, beside the loopback, none by default. Its setting `echo_request` is `acceptance` by default,
which answers a ping, or `refusal`. Its setting `input.policy` is `drop` by default, which ignores
a packet no rule admits, or `rejection`, which answers it with a refusal. Its setting
`forwarding.policy` is `acceptance` by default, which forwards every packet as the kernel routes
it, or `drop` or `rejection`, which forward only the replies of known connections and the input
of a trusted interface or a bridge.
