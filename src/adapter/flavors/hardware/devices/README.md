# Devices

The port `flavors.(flavor).hardware.devices`: the manager of the devices of a flavor, which
creates the nodes of its devices and applies the rules other adapters offer in the channel
`devices` of the interface `linux`, and the access to the devices of every resource kind that the
authorization of the flavor grants. A peripheral whose devices only its own vendor identifies, such
as a keyboard of Wooting or a bridge of FTDI, offers the `kinds` of its devices there: the name of a resource kind and the `matches` of its
devices, so the access to that kind reaches exactly them.

Its `rules` are the rules of the flavor itself, none by default, each a text of rules by the name
of its file without the extension, such as `70-wake`, which decides where the rule comes among the
others. Its `settlement` states the `time_bound`, a `duration` in whole seconds, up to which the
manager waits for the events of the devices to settle while the machine starts, the bound of the
manager itself where it states none.
