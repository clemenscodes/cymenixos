# GRUB of Libreboot

The adapter `grub_libreboot` of the port `startup.bootloader`. GRUB already lives in the flash of
the machine as the payload of Libreboot and reads `/boot/grub/grub.cfg`, so the adapter installs
no code and writes the menu alone. Every entry keeps the graphics mode of the payload.
