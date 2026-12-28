# Wg_quick

The adapter `wg_quick` of the port `flavors.(flavor).network.tunnels.(tunnel)`: a WireGuard
tunnel that `wg-quick` brings up from `/etc/wireguard/<interface>.conf`, as the service
`tunnel_<interface>`. Its settings are the `routing_table`, `off` unless it states another, the
`private_key`, the secret of the private key of the tunnel, such as `private_key = ./private_key.age`,
which retains it out of the store, and its `peers`. The adapter offers the private key as the secret
`tunnels/<interface>/private_key` and the preshared key of the peer at a position as
`tunnels/<interface>/peers/<position>/preshared_key` in the channel `secrets` of the interface
`linux`, and the configuration reads each from where the secrets write it.
A peer states its `public_key`, its `preshared_key`, a secret, none by default, the
`allowed_addresses` it reaches, its `keepalive_interval`, none by default, which sends
no packet to retain the connection alive, and its
`endpoint` by its `name` and its `port`, none by default. Its setting `listening_port`, none by
default, which lets the kernel choose a port, is the port of UDP the tunnel listens on, which the
adapter opens through the channel `firewall` of the interface `linux`, and its setting `firewall_mark`, none by default, marks every
packet of the tunnel.

The `maximum` of the `transmission_unit` of the port becomes `MTU`, none by default, which lets
wg-quick derive it from the route, and the `name_servers` of the port become `DNS`, which wg-quick
hands to `resolvconf`, the `resolvconf_program` the resolution of names of the flavor offers in the
channel `name_resolution` of the interface `linux`, which is on the path of the
service. Name servers without a resolution of names are an error at `name_servers`.

The configuration names the addresses and the peers, installs no routes of its own where the
routing table is `off`, and sets the private key and every preshared key from their files after
the interface exists, so that no key reaches the store. Every route of the port is added with
its metric after the interface is up, which lets a route of a local network win over the tunnel.

A peer whose endpoint is a name has no endpoint in the configuration. The service resolves the
address of version 4 of the internet protocol of the name and pins it as the endpoint of the peer,
because a dynamic address changes. It does so again at the duration `intervals.refresh` of the
endpoint, 180 seconds unless it states another, the shortest of its peers, and at the duration
`intervals.retry`, 20 seconds unless it states another, while a name does not resolve yet, as at a
start before the network is up. The service takes the interface down when it stops. It offers its
service in the channel `services` and its program and configuration in the channel `root` of the
interface `linux`.

It depends on the adapters of the secrets of its flavor, `flavors.(flavor).security.secrets`,
as a `required_map`, so a flavor without one is an error at the adapter, whether or not it
states a secret, and it reads the path of a secret from the publication of the adapter of the
secrets that claims it.

It offers the probe `tunnel_<interface>` in the channel `probes`, which expects the interface of the tunnel to exist.
