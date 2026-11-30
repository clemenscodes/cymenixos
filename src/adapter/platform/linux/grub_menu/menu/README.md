# Menu

The part `menu` of the menu of GRUB of the platform, which the adapters `grub_libreboot` and `grub_bios`
share: the settings of a menu of GRUB, its `submenus`, its `appearance` and the `entry_commands`
of every entry, and its `outcome` for a node, its settings and its contributions. The outcome is
the interface of the bootloader, the menu at `/boot/grub/grub.cfg` with its header and the
template of an entry, and the files of the boot, beside `menu_search_path`, the path at which GRUB
finds the menu on the file system of the boot files, and the contributions to the hierarchy: the
steps of the appearance and of the archive of the early files.
