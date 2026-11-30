# Network interfaces

The port `system.hardware.network_interfaces.(interface)`, an `Option`: every network interface of
the machine, an entry named by its role, such as `wired`, with its `hardware_address`, six bytes
in hexadecimal separated by colons, by which the machine knows the interface whatever name the
kernel gives it, and its `wake`, the events that wake the machine over this interface:
`magic_packet`, `unicast`, `multicast`, `broadcast`, `address_resolution` or `physical_activity`,
none by default. An interface is an entry without an adapter, since it is a fact of the hardware.
A hardware address that is no six bytes in hexadecimal is an error at its field.
