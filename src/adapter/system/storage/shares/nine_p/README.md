# 9P

The adapter `nine_p` of the port `system.storage.shares.(share)`: a file system that the host of a
virtual machine shares over virtio with the protocol 9P2000.L, read only, found by its `tag`, with
the loose cache of 9P, which reads a file from the host once and then from the cache of the
kernel, as fits a share whose content does not change while the machine runs, such as a store of
Nix. It
offers its realization in the channel `early` of the interface linux, so the initramfs mounts it below the root in its phase `completion`, after every file system of the
root, so no subvolume such as one at `/nix` hides it, and before it hands off, so a store the host
shares serves the
generation from its start. Every request waits for the main thread of QEMU, so a host busy
with other builds slows a start over 9P far more than a start from an image, as the adapter `erofs`
mounts it, which every gate of CymenixOS uses.

Its setting `memory_writes` states what becomes of a write to the share: false by default, so the
share stays read only, or true, so the initramfs mounts the share at
`/layers/shares/<tag>/share`, a file system in memory at `/layers/shares/<tag>/memory`, and the
overlay of the share below the layer in memory at the mount point, with the module `overlay`. A
write then reaches the layer in memory alone and is gone at the next start, and the share itself
never changes, as a store of Nix needs it whose daemon sets the owner of the store and registers
paths.
