# Wg_quick

The adapter `wg_quick` of the port `flavors.(flavor).network.tunnels.(tunnel)`: a WireGuard
tunnel that `wg-quick` brings up from `/etc/wireguard/<interface>.conf`, as the service
`tunnel_<interface>`. Its settings are the `routing_table`, `off` unless it states another, the
`private_key_file` that keeps the private key of the tunnel out of the store, and its `peers`.
A peer states its `public_key`, the `preshared_key_file`, none by default, the
`allowed_addresses` it reaches, its `keepalive_seconds`, 0 for none by default, and its
`endpoint` by its `name` and its `port`, none by default.

The configuration names the addresses and the peers, installs no routes of its own where the
routing table is `off`, and sets the private key and every preshared key from their files after
the interface exists, so that no key reaches the store. Every route of the port is added with
its metric after the interface is up, which lets a route of a local network win over the tunnel.

A peer whose endpoint is a name has no endpoint in the configuration. The service resolves the
address of version 4 of the internet protocol of the name and pins it as the endpoint of the
peer, because a dynamic address changes. It does so again at the interval `intervals.refresh` of
the endpoint, 180 seconds unless it states another, the shortest of its peers, and at the
interval `intervals.retry`, 20 seconds unless it states another, while a name does not resolve
yet, as at a start before the network is up. The service takes the interface down when it stops.
