# Share layers

The mounts every adapter of the port `system.storage.shares.(share)` shares, whatever brings
the share to the machine. An adapter states the modules of the kernel its share needs, its
`share_invocation`, the mount of its share by its tag at a directory, and its `share_settings`,
which add to the invocation of that mount, such as the retries of a share on a block device that
the kernel finds only a moment after the start. It receives `work`, which takes the boolean
of its setting `memory_writes` and yields the value of the channel `early` of the interface
`linux` that the adapter offers.

Without writes to memory, the initramfs mounts the share below the root at its mount point in
the phase `completion`, after every file system of the root, read only. With writes to memory,
it mounts, in the phase `completion` as well, the share at `/layers/shares/<tag>/share`, a file
system in memory at `/layers/shares/<tag>/memory`, and the overlay of the share below the layer
in memory at the mount point, with the module `overlay`, so a write reaches the layer in memory
alone and the share itself never changes.

Once the overlay is mounted, `layer_handoff` of the platform moves the share and the layer in
memory of every tag below `/run/layers/shares/<tag>` of the new root, so `switch_root` finds no
mount left in the old root and the overlay retains its layers.
