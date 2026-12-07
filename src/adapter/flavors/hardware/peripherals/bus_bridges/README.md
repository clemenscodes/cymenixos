# Bus bridges

The port `flavors.(flavor).hardware.peripherals.bus_bridges`: the bridges of the universal serial
bus to SPI, I2C and JTAG of a flavor, through which a tool of a person reads or writes a chip, such
as the TPM of another machine or a flash. Its adapter names the devices of the resource kind
`bus_bridge` to the device manager, so an account reaches them through a grant of `bus_bridge`
with `use`, and without root.
