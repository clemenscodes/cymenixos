# Bluetooth

The port `flavors.(flavor).hardware.radio.bluetooth`: the bluetooth controller of a flavor with its
daemon. Its `controller` states the `mode` of the controller, `dual_mode` by default, both the
basic rate with its enhanced data rate and low energy, or `basic_rate` or `low_energy` alone, its
`connection`, `normal_connection` by default or `fast_connection`, which shortens the time a device
needs to connect at the cost of power, and its `power`, `manual_control` by default or
`automation`, which powers the controller on once it appears, also at the start of the machine.
