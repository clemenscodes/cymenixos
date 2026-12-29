# UEFI image

The adapter `uefi_image` of the port `system.startup.signature`: the program of the bootloader for
UEFI as its owner signed it, the setting `image`, a file of the configuration, and the
`certificates` of the keys of the database that may have signed it, in PEM. It states both as its
interface; the bootloader checks the image against its own program and the certificates while it
builds the tree of the EFI system partition.

The keys of Secure Boot of the firmware come from the same settings: `certificates` and the
SHA-256 `digests`, such as the digest of the driver of the option ROM of a graphics card that the
firmware measures into PCR 2, form `db`; `exchange_keys` form `KEK`; and `platform_key`, a
certificate in PEM, is `PK`. `platform_update` is a file with the update of `PK` that its own key signed, none by
default, for a firmware that refuses a `PK` without that signature. The bootloader `grub_efi` writes them in the phase `signature`,
only while the firmware is in Setup Mode, as `grub/menu/enrollment` of the bootloader states, so no
key of a vendor is needed beside those of the owner.

Its setting `signing` states how it signs. `signer`, none by default, names the `key` and the
`certificate` with which its part `signing` signs the programs of EFI, and the `engine` of `sbsign`
for a key that is no file. `hardware_tokens`, false by default, signs with the hardware tokens of
the flavors instead: the adapter depends on `flavors.(flavor).security.tokens.hardware_token` of
every flavor, reads the programs every token states in its `signature`, hands them the `key` of
the signer, such as the URI of PKCS#11 `pkcs11:id=%02;type=private`, and refuses a signature
with the hardware tokens where no token states them. Its interface states the programs of the part
`signing` as `signing`: `image`, which signs programs of EFI with the signer, and `file`, which
writes the detached OpenPGP signatures of boot files through the hardware tokens, none without
them. Its part `verification` is the `verification` of its interface.

In a machine that QEMU emulates it offers its removal in the channel `emulation`, since its signature asks a card of the owner.
