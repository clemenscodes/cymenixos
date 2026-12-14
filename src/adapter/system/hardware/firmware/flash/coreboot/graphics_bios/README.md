# Graphics BIOS

The part `graphics_bios` of the adapter `coreboot`: the option ROM of the graphics that the vendor
ships inside an update image, such as the VGA BIOS of Lenovo for a ThinkPad. It fetches the
`image` from its `url` with its `hash`, takes the El Torito boot image out of it, copies the
`member` at its `path` from the FAT file system that starts `offset` bytes into that boot image,
splits that firmware file into its sections with `uefiextract`, and yields the one section whose
SHA-256 is the `digest`. No section with that digest is an error, so the option ROM in the flash is
always exactly the one the settings name.
The `digest` is also the hash of its fixed output, so Nix verifies the option ROM itself and its
path in the store depends on its name and its digest alone, never on how the part extracts it.
