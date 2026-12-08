# EROFS

The adapter `erofs` of the port `system.storage.shares.(share)`: an image of EROFS, the read only
file system of Linux, that the host of a virtual machine attaches to it as a block device and whose
label is the `tag` of the share, such as an image of the closure of a generation that a gate in
QEMU attaches as the store. The initramfs mounts it by that label below the root as a step of its
completion, after every file system of the root, and retries the mount as long as a device of a
disk may still appear, since the kernel finds a block device only a moment after its start. Each
file of the image is a block of the device, which the kernel reads once and then keeps in its
cache, so a share that a program reads often, as a store of Nix, never asks the host again.

Its setting `writes` states what becomes of a write to the share, as `share_layers` of the
platform states it: `refusal` by default, so the share stays read only, or `memory`, so a write
reaches a layer in memory alone and is gone at the next start.
