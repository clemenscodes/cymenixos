# Share layers

The mounts every adapter of the port `system.storage.shares.(share)` shares, whatever brings the
share to the machine. An adapter states the modules of the kernel its share needs, its
`share_invocation`, the mount of its share by its tag at a directory, and its `share_settings`,
which add to the step of that mount, such as the retries of a share on a block device that the
kernel finds only a moment after the start. It receives the enumeration `write_modes` for its
setting `writes` and the work of the initramfs for each of them in `works`.

With `refusal`, the initramfs mounts the share below the root at its mount point, after every file
system of the root. With `memory`, it mounts the share at `/layers/shares/<tag>/share`, a file
system in memory at `/layers/shares/<tag>/memory`, and the overlay of the share below the layer in
memory at the mount point, with the module `overlay`, so a write reaches the layer in memory alone
and the share itself never changes.
