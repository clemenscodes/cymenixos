# 9P

The adapter `nine_p` of the port `system.storage.shares.(share)`: a file system that the host of a
virtual machine shares over virtio with the protocol 9P2000.L, read only, found by its `tag`. The
initramfs mounts it below the root before it hands off, so a store the host shares serves the
generation from its first step. A gate in QEMU boots this way with the store of its build, so no
image ever contains a copy of the store.
