# The gate of the signed start

The machine and the image of the flash of the gate `flash_rescue`, but the gate signs every file
below `/boot` of the disk with the card of `foreign_code` before QEMU starts, as the plan
`signature` of `cymenixos boot` does: it copies the root partition out of the disk, reads `/boot`
with `debugfs`, signs every file with `gpg` and writes every signature back beside its file. The
GRUB of the flash must then accept the menu of the disk, its kernel and its initramfs and start
the machine to its login prompt, and the refusal of an unsigned menu is an error on its console.
