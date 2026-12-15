# Network

The structures of the network of a flavor, which the ports below `flavors.(flavor).network` share.

| Structure | What it is |
|---|---|
| `firewall.opening` | a `port`, or a `range` of ports, of the `transmission_control_protocol` or the `user_datagram_protocol` that the firewall opens, exactly one of the two, on every interface, or on the `interface` it names alone, such as `virbr0`, where a trailing `*` names every interface whose name begins with the text before it, and for every source, or for the `sources` it names alone, addresses or networks of version 4 or 6 |
| `firewall.port_range` | a range of ports from its `start` to its `end`, which is no smaller than the start |
| `firewall.interfaces` | the interfaces of the firewall: the `trusted_names`, the interfaces whose input it accepts whole, each the name of an interface as an opening names it |
| `firewall.work` | what the firewall receives: the openings of every adapter that listens, and the `bridges`, the interfaces of a bridge of a virtual network, on each of which the firewall opens the lookup of addresses and of names for its guests |
| `wifi.settings` | the wifi networks a connection joins, each a profile by its name |
| `wifi.network` | a wifi network: its `name`, which is the SSID it broadcasts, or its `secret_name`, a secret that contains the SSID where the SSID is no text of the configuration, exactly one of the two, its `passphrase`, a secret, such as `passphrase = ./home.age` beside the setting, so the passphrase never enters the store, its `automatic_connection`, true by default, so it joins it by itself, or false, so it joins it only on request, its `cable_precedence`, false by default, or true, so it joins it only
while no cable is connected, its `priority`, its `key_management`, `pre_shared_key` by default, which is WPA2 personal, or `simultaneous_peer_authentication`, which is WPA3 personal, its `concealment`, false by default and true for a network that hides its name, and the `addressing` of version 4 and version 6 of the internet protocol |
| `addressing` | the method by which a network, wifi or ethernet, obtains its addresses of `internet_protocol_version_4` and `internet_protocol_version_6`: `automatic`, the default, `link_local`, `shared` with other machines, or none, so the network obtains no address of that version, and its `fixed_address_version_4`, an address of version 4 with its prefix, its `gateway` and its `name_servers`, which replaces the method of version 4 where it is stated |
| `ethernet.settings` | the wired networks a connection joins, each a profile by its name, on every device of ethernet with its cable plugged in |
| `ethernet.network` | a wired network: its `automatic_connection` as for a wifi network, its `priority`, with which it wins over a wifi network of a lower one, and its `addressing` |
| `tunnel.route` | a route a tunnel adds, by its destination and its metric |

The keys and the peers of a tunnel belong to the protocol of its adapter and are settings of that
adapter, such as `wg_quick`.
