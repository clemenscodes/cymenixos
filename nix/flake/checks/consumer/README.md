# Consumer

Boots a machine in QEMU as the repository of a machine states it: its configuration, and a port
and an adapter of its own in its own `src`, `flavors.(flavor).banner` with the adapter `console`,
which the platform merges into the tree of CymenixOS through `extension`. The gate fails unless
the console states the banner within 20 seconds from the start of QEMU.
