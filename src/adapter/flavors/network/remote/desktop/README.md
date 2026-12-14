# Desktop

The port `flavors.(flavor).network.remote.desktop`, an `Option`: the desktop of the flavor for a
account that reaches it over the network. Its node selects a list of adapters, each a service of a
remote desktop, side by side, since each speaks a protocol of its own on ports of its own. A service of the machine shows the client what the
display of the flavor shows, and acts with the input of the client in the session in front of
it, so whoever controls the client acts in every session the display shows. The port states no
setting and no dependency, since the protocol, its ports, the needs of the service and what it
reads of the flavor belong to its adapter.

An adapter declares what the identity of its service needs, as the section "Permissions" of
`docs/ARCHITECTURE.md` states it, and offers those needs in the channel `authorization`, which the
adapter of `flavors.(flavor).security.authorization` reads and where the operator acknowledges
every escalation among them.
