# Graphics

The port `flavors.(flavor).hardware.graphics.(device)`: the drivers of the graphics of a flavor.
Every entry is one kind of graphics device with its adapter, such as the drivers of mesa for an
integrated graphics beside those of another vendor for a second card, and every program of the
flavor finds the drivers of every entry.

The interface of every entry states the `session_variables` its drivers give every session, each a
`name`, its `separator` and its `value`, the same values its adapter contributes to the hierarchy,
so a service that starts programs of its own, such as the remote desktop, reaches the drivers
without reading a file of the hierarchy, its `vulkan`, the `presence` or the `absence` of a driver
of Vulkan, and its `commands`: the `load`, none by default, a command that prints the load of the
device as one line of JSON, an object with a short `text`, a `tooltip` with every reading and a
`class`, `normal`, `warning` or `critical`.
