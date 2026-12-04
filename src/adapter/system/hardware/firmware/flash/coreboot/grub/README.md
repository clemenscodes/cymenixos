# GRUB

The part `grub` of the adapter `coreboot`: GRUB of nixpkgs built for the platform `coreboot` of
the target `i386`, whose `grub-mkimage` makes the image of GRUB that coreboot or the SeaBIOS of
Libreboot starts from the CBFS, with the modules of that platform, among them `cbfs`, which reads
the CBFS as `(cbfsdisk)`, and `pgp`, which checks signatures.
