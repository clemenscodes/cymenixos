# Optical boot

Boots a machine in QEMU from its ISO as a CD-ROM: its disks have the adapter `optical_image`, its
pool of the root the adapter `iso9660` and its root partition the file system `squashfs`, its
firmware is `bios` and its bootloader `grub_bios`. The BIOS of QEMU loads GRUB from the disc
through El Torito, GRUB reads its menu from the disc and starts the console flavor, and the
initramfs finds the disc by its volume identifier and mounts the squashfs on it below a layer in
memory as the root. A program of the flavor checks with `findmnt` that the root is an overlay and
reports it on the console. The gate fails unless the console shows that report and the login
prompt within 20 seconds from the start of QEMU.
