# The cases of the bind_mount

Every case runs the implementation of the adapter `bind_mount` with plain values in place of its
packages, ports and file systems, and compares the steps it hands to the initramfs, their names,
predecessors, programs and arguments, and its errors with the expectation, for a location on a
partition, on a subvolume and on a volume.
