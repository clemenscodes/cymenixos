# Virtual private network

The port `flavors.(flavor).network.virtual_private_network`, an `Option`: a provider of a virtual
private network. Its setting `account_file` names the file that contains the account of the flavor
with the provider. Its setting `local_network` is `isolation` by default, which blocks the local
network beside the tunnel, or `access`, which keeps it reachable. Its setting `connection.start`
is `manual` by default, so the flavor connects only when a person asks, or `automatic`, so it
connects at every start and whenever the provider allows. It depends on the resolution of
names, where the flavor has one, to hand over the nameservers of its tunnel.
