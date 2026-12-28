# Signed files

The part `signed_files` of the menu of GRUB: which files of the boot the signature of the start
signs, and when. The signing itself belongs to the port `system.startup.signature`, whose `signing`
the bootloader hands this part, so no GRUB knows a card or a tool of signing.

Where the bootloader states a `signature`, its setting with the `public_keys` of the cards and maybe
the `signer`, or an `image_signing`, the program of the port that signs programs of EFI, its
invocation of `boot-signature-files` in the phase `signature` runs once `cymenixos boot` has written the menu, with the
root of the installation, empty on the machine itself, as its argument. With an `image_signing` it
first hands that program every file of the boot directory that is no signature, the GRUB at
`EFI/BOOT/BOOTX64.EFI` below the `efi_system_directory`, `/efi` for `grub_efi`, and every driver
below the `efi_driver_directory`, `EFI/cymenixos/drivers`, which the part `firmware_driver` writes
before this invocation, so the card signs GRUB, every driver and every kernel in one run, and a program a
certificate of the port already verifies retains its signature. With a `signature` it then hands the
program `file` of the signing the signer, the public keys and the exclusion of `grubenv`, the block
of the environment that GRUB writes and reads without its signature, and the boot directory and the
directory of the menu, so every file there, the menu, every kernel and initramfs, the archive of the
early files, the font and the theme, gets a detached signature such as a GRUB in a flash that
checks signatures demands. Without either, it yields no invocation.

The menu lists the invocation after every measured program of the bootloader, such as the sealing
of the host key of the early remote shell, so a start the card could not sign, because no card was
reachable, still has every key the TPM releases to it and stays reachable for its unlock. A
signature never changes what the firmware measures, since the Authenticode digest leaves the table
of certificates out.
