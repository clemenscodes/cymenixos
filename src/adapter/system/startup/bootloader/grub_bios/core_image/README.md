# Core image

The part `core_image` of the adapter `grub_bios`: the core image of GRUB for the BIOS in the
`format` its caller names, built with `grub-mkimage`: `i386-pc` for the partition of the purpose
`boot_code` of a disk, or `i386-pc-eltorito` for the image the BIOS loads from an optical disc
through El Torito. The modules a menu of the bootloader needs are built in: the reading of GPT,
ext4, btrfs and ISO 9660, the search, the menu, the start of Linux and the graphics of an
appearance. Its embedded configuration searches every disk for the menu at `menu_search_path` and
reads it, so the image needs no module and no file of its own on the disk.
