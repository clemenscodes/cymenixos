# GRUB

The family `grub`: what the adapters of GRUB of the port `system.startup.bootloader` share,
`grub_libreboot`, `grub_bios` and `grub_efi`. Its `menu` is the menu of GRUB every one of them
writes, as `menu/README.md` states, and its `installation` the code of GRUB for every kind of start
that a GRUB which a firmware starts from a disk places, as `installation/README.md` states, with
the `core_image` that `core_image/README.md` describes. Every adapter reads the family from
`cymenixos.tree.families."system/startup/bootloader/grub"`, so no adapter imports another and the
platform knows no GRUB.
