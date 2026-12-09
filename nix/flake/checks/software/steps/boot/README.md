# Boot

The first step of the check `software`: the generation of a machine of the platform Linux, started
in QEMU through GRUB as the payload of Libreboot, which loads the
menu the adapter `grub_libreboot` wrote, the kernel `linux`, the initramfs `cpio`, `runit`,
`eudev` and `agetty` on the serial console, the root `ext4`, and the userland `busybox`, so one
BusyBox is the shell at `/bin/sh` and every basic tool of the flavor. The step fails unless the
serial console shows `cymenixos login:` within 20 seconds from the start of QEMU.
