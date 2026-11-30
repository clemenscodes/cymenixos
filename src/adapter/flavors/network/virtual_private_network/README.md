# Virtual private network

The port `flavors.(flavor).network.virtual_private_network`, an `Option`: a provider of a virtual
private network. Its setting `account_file` names the file that contains the account of the flavor
with the provider. It depends on the resolution of names, where the flavor has one, to hand over
the nameservers of its tunnel.
