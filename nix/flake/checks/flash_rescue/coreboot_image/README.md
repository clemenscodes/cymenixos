# coreboot image

The part `coreboot_image` of the gate: coreboot of the source of `cbfstool` of nixpkgs, built with
its toolchain for the board `qemu-i440fx` of QEMU, an image of 16 MiB without a payload, which the
gate gives to the writer of the flash as the saved image, as a machine of Libreboot gives its own.
