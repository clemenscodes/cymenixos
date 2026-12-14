# Bus bridges

The port `flavors.(flavor).hardware.peripherals.bus_bridges`, an `Option`: the bridges of the
universal serial bus to SPI, I2C and JTAG of a flavor, through which a tool of an account reads or
writes a chip, such as the TPM of another machine or a flash. Its node selects a list of adapters,
side by side, such as the bridges of FTDI beside those of another maker. Each adapter names the
devices of the resource kind `bus_bridge` to the device manager, so an account reaches them through
a grant of `bus_bridge` with `use`, and without root.
