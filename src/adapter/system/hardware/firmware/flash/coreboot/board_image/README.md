# Board image

The part `board_image` of the adapter `coreboot`: coreboot of the source of `cbfstool` of nixpkgs,
built with its toolchain from the `configuration` of a board, such as the file `config` in the
CBFS of a saved image of Libreboot, without a payload and without the descriptor, the ME and the
GbE, which stay those of the saved image, and with the protection of the flash: the controller
locks the whole flash read only through its protected ranges, sets the lock of its configuration,
and lets only SMM write the BIOS region. The build fails where the board does not retain one of these
options, so no image leaves it without its protection.

Its `options`, the `switches` and the `values` of the setting `protection.options` of the adapter
with the graphics BIOS among them, replace every line of the configuration that names one of them
before that protection is added, so the protection always comes last.
