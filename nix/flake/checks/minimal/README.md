# Minimal

The gate of the least machine CymenixOS starts: the five ports every machine needs to reach a
account and nothing else, a bootloader, the kernel `linux`, the initramfs `cpio`, the userland
`busybox` and the init `shell`, without accounts, a logging or a host name. The kernel offers its
modules to the root of every flavor, so the init `shell` composes the root with the userland, whose
activation hands over to the shell of the console, and the gate types a command there whose answer,
`42`, only a running shell computes. It fails unless the console reports the shell and then that
answer within the bounds of the gates, so every port beyond those five stays one a machine may
leave out.

The gate states what the five ports need from QEMU and nothing more: the modules `virtio_pci`
and `virtio_blk` of its disk in the initramfs, and the console `ttyS0` of the kernel, so the shell
answers on the serial line the gate reads.
