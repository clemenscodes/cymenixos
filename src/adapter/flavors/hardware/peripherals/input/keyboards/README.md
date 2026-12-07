# Keyboards

The port `flavors.(flavor).hardware.peripherals.input.keyboards`: a keyboard of a flavor that keeps
profiles and settings of its own, with the tools that change them. Its adapter names the devices of
the resource kind `keyboard_configuration` to the device manager, so an account reaches them
through a grant of `keyboard_configuration` with `use`, and gives the flavor the tools of the
keyboard.
