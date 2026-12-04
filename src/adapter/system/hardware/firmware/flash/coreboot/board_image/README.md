# Board image

The part `board_image` of the adapter `coreboot`: coreboot of the source of `cbfstool` of nixpkgs,
built with its toolchain from the `configuration` of a board, such as the file `config` in the
CBFS of a saved image of Libreboot, without a payload and without the descriptor, the ME and the
GbE, which stay those of the saved image, and with the protection of the flash: the controller
locks the whole flash read only through its protected ranges, sets the lock of its configuration,
and lets only SMM write the BIOS region. The build fails where the board does not keep one of these
options, so no image leaves it without its protection.

Its layout, `flash_layout.fmd`, keeps the BIOS region of the image of Libreboot, the 8 MiB at
4 MiB, with the cache of the training of the memory at its start, and places the map of the flash
and the whole CBFS in its last 4 MiB, the second chip of a ThinkPad W541. An external programmer
then rewrites coreboot through that chip of 4 MiB alone, whose clip needs no change on the board,
and the rest of the BIOS region below it stays unused.
