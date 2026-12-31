# Keyboards

The port `flavors.(flavor).hardware.peripherals.input.keyboards`, an `Option`: the keyboards of a
flavor that retain profiles and settings of their own, with the tools that change them. Its node
selects a list of adapters, side by side, such as the keyboards of Wooting beside those of another
maker. Each adapter names the devices of the resource kind `keyboard_configuration` to the device
manager, so an account reaches them through a grant of `keyboard_configuration` with `use`, and
gives the flavor the tools of its keyboards.

Its interface states the `commands` of the keyboards of an adapter, each a list of the program and
its arguments: the `profiles`, with the
`listing`, a command that prints the profiles as one line of JSON, an object with the `text` of the
active profile and a `tooltip` that lists every profile, the `forward_switch`, which switches to
the profile after the active one, and the `backward_switch`, which switches to the one before it,
so a panel or a binding of the desktop switches the profiles without knowing the tool of the
keyboards.
