# The cases of the menu of GRUB

Every case calls `platform.grub_menu` with a node whose boot files are mounted at `/boot/`, the
settings of the menu and the contributions of the bootloader, and compares its settings, the
interface of its outcome and its contributions with the expectation. One case asks for the entry
`Firmware setup` and expects it after the header and the default after it.
Other cases declare the depth of the fallback, leave out the firmware setup and `Restart`, and name
them anew, and compare the header with the expectation.
