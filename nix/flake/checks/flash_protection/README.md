# The gate of the protection of the flash

The part `board_image` of the adapter `coreboot` builds coreboot for the ThinkPad W541 from the
configuration of its image of Libreboot in `foreign_code` twice, without and with its `lock`. The
gate demands that the configuration in the CBFS of the first locks nothing, `BOOTMEDIA_LOCK_NONE`,
so the flash stays writable until the owner turns the lock on, that the second locks the flash
through the controller, read only as a whole, with writes in SMM alone, and that the BIOS region
is the 8 MiB at 4 MiB of an image of 12 MiB, as in the image of Libreboot. It then gives the writer of the flash of a machine with that `protection`
a saved image with a marker in its CBFS, and the written image must have lost the marker, since
the writer replaced the BIOS region, and must contain the GRUB as `fallback/payload`, and the
menu, the kernel, the initramfs and the font of the rescue, none of them empty, each of which the
gate extracts and checks against its signature with `gpg --verify`, without which the first menu of every start shows boxes for its
letters. QEMU cannot show the lock itself, since it emulates no controller of SPI of Intel; the
first start on the machine shows it in the log of coreboot.
