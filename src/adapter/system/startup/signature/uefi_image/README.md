# UEFI image

The adapter `uefi_image` of the port `system.startup.signature`: the program of the bootloader for
UEFI as its owner signed it, the setting `image`, a file of the configuration, and the
`certificates` of the keys of the database that may have signed it, in PEM. It states both as its
interface; the bootloader checks the image against its own program and the certificates while it
builds the tree of the EFI system partition.
