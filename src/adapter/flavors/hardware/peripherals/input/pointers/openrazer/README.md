# OpenRazer

The adapter `openrazer` of the port `flavors.(flavor).hardware.peripherals.input.pointers`: the
pointers of Razer through the drivers of OpenRAZER, whose settings, such as the resolution, the
rate of polling and the lighting, the drivers expose as attributes. It contributes the module set
`openrazer` to the kernel, so the drivers are built for the kernel of the flavor, and the rules of
OpenRAZER to the device manager, built from its source: `99-razer.rules` binds every device of the
vendor `1532` to its driver through `razer_mount` and gives its nodes and its attributes the group
`pointer_configuration` in place of `plugdev`. The same devices are the resource kind
`pointer_configuration`, so the access of a grant of `pointer_configuration` reaches them with
the mode `0660` and, where the grant binds them to presence, the active local session.

The daemon of OpenRAZER, `openrazer-daemon`, and Polychromatic, which changes the settings through
it, are programs of the hierarchy. The daemon is a service of the session bus, `org.razer`, which
the bus starts as the account whose program first asks for it, from `/bin/openrazer-daemon`, so it
reaches the attributes as that account and no service of the machine runs.
