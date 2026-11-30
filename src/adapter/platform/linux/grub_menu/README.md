# The menu of GRUB

What every adapter of the bootloader that is a GRUB shares, `grub_libreboot` and `grub_bios`: the
settings of a menu of GRUB and its outcome, from the part `menu`, which reads the parts
`early_archive` and `appearance`. The platform hands it to the declarations as `platform.grub_menu`,
a function of the core, the ports and the packages of the adapter that calls it, so no adapter
imports another.
