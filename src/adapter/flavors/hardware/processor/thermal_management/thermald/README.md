# Thermald

The adapter `thermald` of the port `flavors.(flavor).hardware.processor.thermal_management`. It
runs the daemon of Intel that keeps the processor cool as the service `thermald`, which starts
only once the system bus runs, since the daemon takes its name on the bus at its start and loses
it where the bus is not there yet, and it gives the message bus the policy of the daemon.
