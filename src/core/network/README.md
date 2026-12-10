# Network

The structures of the network of a flavor, which the ports below `flavors.(flavor).network` share.

| Structure | What it is |
|---|---|
| `firewall.opening` | a port of the `transmission_control_protocol` or the `user_datagram_protocol` that the firewall opens, on every interface, or on the `interface` it names alone, such as `virbr0`, where a trailing `*` names every interface whose name begins with the text before it |
| `firewall.work` | what the firewall receives: the openings of every adapter that listens, and the `bridges`, the interfaces of a bridge of a virtual network, on each of which the firewall opens the lookup of addresses and of names for its guests |
| `wifi.settings` | the wifi networks a connection joins, each a profile by its name, and the file of secrets their texts may name with `$name` |
| `wifi.network` | a wifi network: its `name`, which is the SSID it broadcasts, its `passphrase`, read at run time from exactly one source, the `file` that contains it or the `variable` of the file of secrets that names it, so the passphrase never enters the store, its `priority`, and the `addressing` of version 4 and version 6 of the internet protocol |
| `addressing` | the method by which a network, wifi or ethernet, obtains its addresses of `internet_protocol_version_4` and `internet_protocol_version_6`: `automatic`, the default, `link_local`, `shared` with other machines or `disabled`, and its `fixed_address_version_4`, an address of version 4 with its prefix, its `gateway` and its `name_servers`, which replaces the method of version 4 where it is stated |
| `ethernet.settings` | the wired networks a connection joins, each a profile by its name, on every device of ethernet with its cable plugged in |
| `ethernet.network` | a wired network: its `priority`, with which it wins over a wifi network of a lower one, and its `addressing` |
| `tunnel.route` | a route a tunnel adds, by its destination and its metric |

The keys and the peers of a tunnel belong to the protocol of its adapter and are settings of that
adapter, such as `wg_quick`.
