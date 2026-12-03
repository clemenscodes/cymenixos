# The cases of the boot menu

Every case calls `platform.boot_menu` with a bootloader, three flavors and a default
flavor, and compares the order of the flavors, the location of a path below the mount point of
the boot files and the text of the menu with the expectation.
