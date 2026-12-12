# Lighting

The port `flavors.(flavor).hardware.peripherals.lighting`, an `Option`: the lighting of the devices
of a flavor, the lights of its system board, its memory, its graphics, its fans, its keyboards and
its mice, which the flavor gives a look, switches on and off, and dims. Its node selects a list
of adapters, side by side, each a service of the lighting, such as OpenRGB beside the service of a
maker that reaches devices OpenRGB does not.

Its `devices` name every lit device by its role, such as `memory`. Every device states its
`controller`, the `name` its controller reports and, where several controllers report the same
name, its `serial`, and its `looks`: its `illumination`, the look it shows while the lighting is
on, and its `darkness`, the look it shows while the lighting is off, or, where the configuration
states none, the way the device itself goes dark, which the adapter chooses. A look is its `effect`,
the name of a mode as the controller reports it, such as `Rainbow Wave` or `Static`, its `colors`,
each a text of six hexadecimal digits that repeat over the colors of the effect, its `speed_percent`
and its `brightness_percent` within the range of the device, and its `direction`: `left`, `right`,
`top`, `bottom`, `horizontal_axis` or `vertical_axis`. The `zones` of a device name every zone of
addressable lights that a configuration resizes, by its role, with the `name` its controller reports
and its `size`, the count of its lights.

The lighting reads the theme of the flavor, `flavors.(flavor).appearance.theme`, when the flavor
states one: an adapter colors every look that states no `colors` with the theme, so the lit devices
follow the palette of the desktop. Its setting `appearance` is the exception of the lighting, a
structure of the core `appearance`: its `theme` replaces the values of the theme it states, and
`appearance.theme.presence = "absence"` declines the theme, so every look keeps exactly the colors
it states.

Its `schedule` states the time of the day, an `hour` and a `minute`, at which the lighting goes
dark, `darkness`, and at which it lights up again, `illumination`. A time the configuration leaves
out switches nothing.

The lighting is a resource of the kind `service_endpoint` of the machine: its action `use`
switches the lighting on and off, dims it and sets the look of a device, and its action
`administer` changes the devices it reaches.

Its interface states the `commands` of every adapter: `status`, which prints the state of the
lighting, `toggle`, which switches it on or off, and `brightness`, which takes the brightness in
percent, such as `50`, `+25` or `-25`, as its last argument, so a panel or a binding of the desktop
switches the lighting without knowing the service that drives it.
