# proc route

The adapter `proc_route` of the port `BroadcastSource` of the family `transition`: it reads the
routes of the main table from `/proc/net/route`, retains every route without a gateway to a network
larger than one host, the networks attached directly to an interface, and yields the broadcast
address of each network whose interface is up and broadcasts, as `/sys/class/net/<interface>/flags`
states. A tunnel of WireGuard broadcasts nothing and a route to one host has no broadcast, so a
magic packet reaches every local network and never a tunnel that takes the default route.
