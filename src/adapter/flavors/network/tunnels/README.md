# Tunnels

The port `flavors.(flavor).network.tunnels.(tunnel)`, an `Option`: the tunnels of a flavor to peer
networks, any number of them, each an entry with its adapter. A tunnel states the name of its
interface in `interface_name`, its `addresses` and the `routes` it adds, each by its destination
and its metric, the `maximum` of its `transmission_unit`, none by default, which leaves the MTU to its
adapter, and its `name_servers`, none by default, which the resolution of names of the flavor
receives while the tunnel is up. It depends on the resolution of names, where the flavor has one.
Its keys and its peers belong to the protocol of its adapter and are settings of
that adapter.
