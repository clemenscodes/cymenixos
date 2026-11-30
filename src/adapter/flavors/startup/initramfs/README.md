# Initramfs

The port `flavors.(flavor).startup.initramfs`: the archive the kernel of the same flavor unpacks
and starts. Its settings are its kernel `modules`: `modules.start`, those it loads at its start,
and `modules.demand`, those it contains for a later request. It receives the early work of other
ports: their modules, the steps of the console, of the block devices, of the resumption and of
the root, and archives it prepends.
