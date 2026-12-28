# Connection

The port `flavors.(flavor).network.connection`, an `Option`: which networks the flavor joins and
which kinds of devices it manages. `managed_device_kinds` names the kinds among `ethernet`, `wifi`
and `wwan`, all three unless it states fewer.

`wifi.networks` states every wifi network by the name of its profile, each with its `name`, which
is the SSID it broadcasts, or its `secret_name`, a secret that contains the SSID, exactly one of the
two, its `passphrase`, a secret, such as `passphrase = ./home.age` beside the
setting, its `automatic_connection`, true unless it states
false, so the flavor joins it only on request, its `priority`, its `key_management`, `pre_shared_key` unless it states
`simultaneous_peer_authentication`, its `visibility`, `broadcast` unless it states
`concealment` for a network that hides its name, and the `addressing` of
`internet_protocol_version_4` and
`internet_protocol_version_6`, `automatic` for both unless it states `link_local`, `shared` or
`disabled`, or a `fixed_address_version_4` with its `gateway` and its `name_servers`, such as the
address a machine retains at home so another machine reaches it by that address.
The passphrase is read where the adapter of the secrets writes it, so it never enters the store.
`ethernet.networks` states every wired network by the name of its profile, with its `automatic_connection`, its
`priority` and its `addressing` alike, which joins every device of ethernet whose cable is plugged in; a wired
network of a higher priority than every wifi network is the one the flavor prefers. A wifi network whose
`cable_precedence` is true yields to the cable: the flavor joins it only while no device of ethernet
is connected, and leaves it as soon as a cable connects. A machine has one address in a network it
reaches by cable and by wifi alike, so a wired network and a wifi network may state the same
`fixed_address_version_4`, and the address then belongs to the cable while a cable is connected and
to the wifi otherwise. Such a wifi network without `cable_precedence` would retain the address beside
the cable, and the port refuses it with an error at its `cable_precedence`.
The state of the
connection survives a start through the persistence of the machine alone.

It depends on the resolution of names, where the flavor has one, and hands it the nameservers of
every network it joins.

Every adapter reads the network interfaces of `system.hardware` and offers the
invocation of the wake of the platform in the phase `transition` in the channel `root` and in the
phase `shutdown` in the channel `services`, and its
rule in the channel `devices`, where an interface states its `wake`, so the wake is set once the card appears, at every
activation and again before the machine powers off.
