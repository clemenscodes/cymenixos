# UEFI image

The adapter `uefi_image` of the port `system.startup.signature`: the program of the bootloader for
UEFI as its owner signed it, the setting `image`, a file of the configuration, and the
`certificates` of the keys of the database that may have signed it, in PEM. It states both as its
interface; the bootloader checks the image against its own program and the certificates while it
builds the tree of the EFI system partition.

The keys of Secure Boot of the firmware come from the same settings: `certificates` and the
SHA-256 `digests`, such as the digest of the driver of the option ROM of a graphics card that the
firmware measures into PCR 2, form `db`; `exchange_keys` form `KEK`; and `platform_key`, a
certificate in PEM, is `PK`. The bootloader `grub_efi` writes them in the plan of the signature,
only while the firmware is in Setup Mode, as `grub_menu/enrollment` of the platform states, so no
key of a vendor is needed beside those of the owner.
