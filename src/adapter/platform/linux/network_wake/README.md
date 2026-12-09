# Network wake

The steps of the wake of the network interfaces, which every adapter of
`flavors.(flavor).network.connection` contributes to the activation and to the shutdown, where an
interface of `system.hardware.network_interfaces` states its `wake`. It receives the interfaces and
the predecessors of its step, and its step `network_wake` runs the program `network-wake`, which
finds every such interface by its hardware address, whatever name the kernel gave it, and sets its
events with `ethtool -s <interface> wol`: `g` for `magic_packet`, `u` for `unicast`, `m` for
`multicast`, `b` for `broadcast`, `a` for `address_resolution` and `p` for `physical_activity`. An
address that no interface has, and a card that refuses its events, such as the e1000 of QEMU, is
reported and ends nothing, so a missing card or one without a wake never stops the start or a
switch of the machine. Since the activation can run before the driver of a card is loaded, the
rule `80-network-wake.rules` of the device manager sets the same events once the interface with
that address appears. It returns `steps`, a function of the predecessors, and `rule_files`.
Without an interface that wakes, there is no step and no rule.
