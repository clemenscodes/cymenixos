# Devices

The port `flavors.(flavor).hardware.devices`: the manager of the devices of a flavor, which
creates the nodes of its devices and applies the rules other ports contribute, and the access to
the devices of every resource kind that the authorization of the flavor grants. A peripheral whose
devices only its own vendor identifies, such as a keyboard of Wooting or a bridge of FTDI,
contributes the `kinds` of its devices: the name of a resource kind and the `matches` of its
devices, so the access to that kind reaches exactly them.
