# The cases of the keyboards

The case reads the port `flavors.(flavor).hardware.peripherals.input.keyboards` itself: its node
selects a list of adapters, a change of an adapter costs an activation, a flavor may leave it out,
and the authority of the machine decides it.
A second case reads its interface, the commands that list the profiles and switch between them.
