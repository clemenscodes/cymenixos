# The gate of the protection of the flash

The part `board_image` of the adapter `coreboot` builds coreboot for the ThinkPad W541 from the
configuration of its image of Libreboot in `foreign_code`, and the gate demands that the
configuration in its CBFS locks the flash through the controller, read only as a whole, with
writes in SMM alone, and that its BIOS region is the 8 MiB at 4 MiB of an image of 12 MiB, as in
the image of Libreboot. It then gives the writer of the flash of a machine with that `protection`
a saved image with a marker in its CBFS, and the written image must have lost the marker, since
the writer replaced the BIOS region, and must contain the GRUB as `fallback/payload` and the signed
rescue. QEMU cannot show the lock itself, since it emulates no controller of SPI of Intel; the
first start on the machine shows it in the log of coreboot.
