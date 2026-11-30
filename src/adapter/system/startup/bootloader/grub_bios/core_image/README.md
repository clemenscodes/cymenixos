# Core image

The part `core_image` of the adapter `grub_bios`: the core image of GRUB for the BIOS, built with
`grub-mkimage`, with the modules a menu of the bootloader needs, the reading of GPT, ext4 and
btrfs, the search, the menu, the start of Linux and the graphics of an appearance, built in. Its
embedded configuration searches every disk for the menu at `menu_search_path` and reads it, so
the image needs no module and no file of its own on the disk.
