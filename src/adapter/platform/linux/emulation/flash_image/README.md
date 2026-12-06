# Flash image

The flash of a machine in QEMU: the `writer` of the port `system.hardware.firmware.flash` of the
machine writes its flash onto `coreboot_image` with the secret key of `test_card`, as it writes
onto the image saved from the flash of a machine, and with a host key of dropbear for the rescue
that the build creates. QEMU then starts the GRUB of that flash, which trusts the cards of its
signature alone and loads only files with a valid signature, and its rescue beside it.
