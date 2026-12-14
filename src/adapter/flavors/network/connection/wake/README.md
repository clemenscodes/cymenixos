# Network wake

The family `wake` beside the adapters of `flavors.(flavor).network.connection`, which
`udhcpc` and `networkmanager` read from
`cymenixos.tree.families."flavors/network/connection/wake"`. Its `wake` yields the
invocations of the wake of the network interfaces, which every adapter of
`flavors.(flavor).network.connection` offers in the phase `transition` of the activation in the
channel `root` and in the phase `shutdown` of the channel `services` of the interface `linux`,
where an interface of `system.hardware.network_interfaces` states its `wake`. It receives the
interfaces, and its invocation runs the program `network-wake`, which finds every such interface by
its hardware address, whatever name the kernel gave it, and sets its events with
`ethtool -s <interface> wol`: `g` for `magic_packet`, `u` for `unicast`, `m` for `multicast`, `b`
for `broadcast`, `a` for `address_resolution` and `p` for `physical_activity`. An address that no
interface has, and a card that refuses its events, such as the e1000 of QEMU, is reported and ends
nothing, so a missing card or one without a wake never stops the start or a switch of the machine.
Since the activation can run before the driver of a card is loaded, the rule
`80-network-wake.rules` of the device manager sets the same events once the interface with that
address appears. It returns `invocations`, the list of invocations, and `rule_files`. Without an
interface that wakes, there is no invocation and no rule.
