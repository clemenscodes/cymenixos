# Remapping

The port `flavors.(flavor).hardware.peripherals.input.remapping`: the remapping of the keys of the
input devices. Its `modifier_maps` each name a `key` that acts as the key of its `modifier` while
another key is pressed with it, and as the key of its `tap` when it is pressed on its own within
the `timeout_milliseconds` of the tap, 120 by default.
