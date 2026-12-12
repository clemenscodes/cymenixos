# Connection

The port `flavors.(flavor).network.connection`, an `Option`: which networks the flavor joins and
which kinds of devices it manages. `managed_device_kinds` names the kinds among `ethernet`, `wifi`
and `wwan`, all three unless it states fewer.

`wifi.networks` states every wifi network by the name of its profile, each with its `name`, which
is the SSID it broadcasts, its `passphrase`, from exactly one source, the `file` that contains it or
the `variable` of `wifi.secret_file` that names it, its `start`, `automatic` unless it states
`manual`, so the flavor joins it only on request, its `priority`, its `key_management`, `pre_shared_key` unless it states
`simultaneous_authentication_of_equals`, its `visibility`, `broadcast` unless it states
`concealment` for a network that hides its name, and the `addressing` of
`internet_protocol_version_4` and
`internet_protocol_version_6`, `automatic` for both unless it states `link_local`, `shared` or
`disabled`, or a `fixed_address_version_4` with its `gateway` and its `name_servers`, such as the
address a machine keeps at home so another machine reaches it by that address.
The passphrase is read from its source at run time, so it never enters the store.
`ethernet.networks` states every wired network by the name of its profile, with its `start`, its
`priority` and its `addressing` alike, which joins every device of ethernet whose cable is plugged in; a wired
network of a higher priority than every wifi network is the one the flavor prefers.
`wifi.secret_file` names the file whose lines `name=value` give the variables that the name of a
network may name as `$name`, so that no name reaches the store either. The state of the
connection survives a start through the persistence of the machine alone.

It depends on the resolution of names, where the flavor has one, and hands it the nameservers of
every network it joins.

Every adapter reads the network interfaces of `system.hardware` and contributes the step
`network_wake` of the platform to the activation and to the shutdown, and its rule to the device
manager, where an interface states its `wake`, so the wake is set once the card appears, at every
activation and again before the machine powers off.
