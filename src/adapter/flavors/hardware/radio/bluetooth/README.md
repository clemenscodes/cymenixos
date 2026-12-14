# Bluetooth

The port `flavors.(flavor).hardware.radio.bluetooth`: the bluetooth controller of a flavor with its
daemon. Its `controller` states the `mode` of the controller, `dual_mode` by default, both the
basic rate with its enhanced data rate and low energy, or `basic_rate` or `low_energy` alone, its
`fast_connection`, false by default, which where true shortens the time a device
needs to connect at the cost of power, and its `automatic_power`, false by default,
which where true powers the controller on once it appears, also at the start of the machine.

The programs that pair and connect its devices are the business of the port
`flavors.(flavor).hardware.radio.bluetooth.manager` below it, so the daemon knows no manager.
