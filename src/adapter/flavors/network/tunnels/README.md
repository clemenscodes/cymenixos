# Tunnels

The port `flavors.(flavor).network.tunnels.(tunnel)`, an `Option`: the tunnels of a flavor to peer
networks, any number of them, each an entry with its adapter. A tunnel states the name of its
interface in `interface_name`, its `addresses` and the `routes` it adds, each by its destination
and its metric. Its keys and its peers belong to the protocol of its adapter and are settings of
that adapter.
