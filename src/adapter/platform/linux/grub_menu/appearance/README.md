# Appearance

The look of the menu of GRUB: its font with the graphics modes it switches to, its background
image and its theme, as the commands at the top of the menu and the steps of the transition that
copy each file below the boot directory, where GRUB reads it.

GRUB for coreboot builds the font, the graphical terminal and its video into its kernel and ships
no module of them, so the menu loads those modules only on other platforms, and `vbe` only on the
platform `pc`. A firmware that keeps its menu on a serial line, the flash of coreboot and the
payload of the gates, exports `serial_terminal` as `present`, and the menu then writes to the
graphical terminal and the serial line together instead of leaving the serial line.
