# The cases of the menu of GRUB

Every case calls `platform.grub_menu` with a node whose boot files are mounted at `/boot/`, the
settings of the menu and the contributions of the bootloader, and compares its settings, the
interface of its outcome and its contributions with the expectation.
