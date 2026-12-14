# FTDI

The adapter `ftdi` of the port `flavors.(flavor).hardware.peripherals.bus_bridges`: the bridges of
FTDI that speak MPSSE, the FT2232H with the product `6010`, the FT4232H with `6011` and the FT232H
with `6014`, all of the vendor `0403`. It offers them in the channel `devices` as the devices of
the resource kind `bus_bridge`, matched on the universal serial bus by their vendor and their
product, so a tool such as `flashrom` or the reading of a TPM over SPI opens them as the account a
grant of `bus_bridge` names, and never as root.

It is built for the interface `linux` of the system, which it states in its `kernel_interfaces`, and
offers its realization in the channel `devices` of that interface, each a list of values in the
structure of its channel.
