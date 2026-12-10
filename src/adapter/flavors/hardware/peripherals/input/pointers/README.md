# Pointers

The port `flavors.(flavor).hardware.peripherals.input.pointers`, an `Option`: the pointers of a
flavor, such as a mouse, whose settings a driver of its own reaches, with the daemon and the tools
of that driver. Its node selects a list of adapters, side by side, such as the pointers of Razer
beside those of another maker. Each adapter names the devices of the resource kind
`pointer_configuration` to the device manager, so an account reaches them through a grant of
`pointer_configuration` with `use`.
