# GRUB of Libreboot

The adapter `grub_libreboot` of the port `system.startup.bootloader`. GRUB already lives in the
flash of the machine as the payload of Libreboot and reads `/boot/grub/grub.cfg`, so the adapter
installs no code and writes the menu alone. Every entry retains the graphics mode of the payload and
runs the `entry_commands` of the settings before it loads the kernel, such as an `echo` of a line.

Its `submenus` come first in the menu, each a `title` and the `menu_path` of another menu that
GRUB loads through `configfile`, such as the saved menu of another operating system, and the
newest generation stays the default entry behind them.

The `appearance` of the settings is the look of the menu at the top of its header. With a `font`,
a file of GRUB's format `pf2`, the menu loads it and switches to the graphical terminal in the
first of the `graphics_modes` the screen offers. With a `background_image`, the menu stretches it
over the screen behind the entries. With a `menu_theme`, the `directory` of a theme of GRUB with
its `theme.txt`, the menu loads the modules of its `image_formats` and every file of its `fonts`,
each named relative to the directory, and shows the theme. Where it states no font, the menu
takes the monospace font of the default flavor, and where it states neither colours nor a
`menu_theme`, a theme filled with the palette of the theme of the default flavor. `theme` and
`fonts.monospace` of the appearance are the exceptions of those concerns, so
`theme = null` retains the colours of GRUB. Invocations of the phase `transition` copy
the font, the image and the theme at every activation into `grub` in the boot directory, where the
menu reads them.

When the bootloader receives early files, an invocation of the phase `transition` packs them at
every activation into the archive `early_files/initramfs.cpio` in the boot directory, readable by
root alone, and every entry loads that archive behind the image of the initramfs, once the file
exists, so the kernel finds every early file at its path in the initramfs. The same invocation is
in the phase `boot`, so `cymenixos boot` packs the archive as well, and the first start of a generation
that another system, such as NixOS, made the next one already finds its key file there.

Its menu, its settings and its phases are those of the menu of GRUB of the platform,
the menu of the family `grub`, which `grub_bios` writes as well.

It depends on the port `system.startup.signature`, where the machine states one, whose program
`file` writes the signatures of the boot files its setting `signature` names; such a setting without
that port is an error.

It reads the values the selected adapters offer in the channel `boot` of the interface `linux`.

In a machine that QEMU emulates it offers in the channel `emulation` to sign nothing, since its signature asks a card of the owner.
