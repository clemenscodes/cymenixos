# transition_infrastructure_volume_growth_child_process

The adapter of the port `volume_growth` that starts the program of the growth of a volume with the
mount point of the boot files as its argument and waits until it ends: the status 0 is an
enlargement of the volume, the status 3 an exhaustion, since the volume reached its limit or contains
no part of that mount point, and every other status or a signal is an error with the program.
