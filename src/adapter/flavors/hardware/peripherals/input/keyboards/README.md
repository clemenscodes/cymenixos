# Keyboards

The port `flavors.(flavor).hardware.peripherals.input.keyboards`, an `Option`: the keyboards of a
flavor that keep profiles and settings of their own, with the tools that change them. Its node
selects a list of adapters, side by side, such as the keyboards of Wooting beside those of another
maker. Each adapter names the devices of the resource kind `keyboard_configuration` to the device
manager, so an account reaches them through a grant of `keyboard_configuration` with `use`, and
gives the flavor the tools of its keyboards.
