# Virtual private network

The port `flavors.(flavor).network.virtual_private_network`, an `Option`: a provider of a virtual
private network. How the flavor proves its account to the provider belongs to the adapter of that
provider. Its setting `local_network.access` is `false` by default, which blocks the local network
beside the tunnel, or `true`, which retains it reachable. Its setting `connection.automation` is
`false` by default, so the flavor connects only when an account asks, or `true`, so it
connects at every start and whenever the provider allows. It depends on the resolution of names,
where the flavor has one, to hand over the nameservers of its tunnel.
