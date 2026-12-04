# Secure Boot

Builds keys of its own for the firmware: a platform key, a key exchange key, two keys of the
database, `first` and `second`, as two cards of an owner, and a `foreign` one, and with
`virt-fw-vars` two stores of the variables of OVMF built with Secure Boot, `own.fd`, which trusts
both keys of the database, and `foreign.fd`, which trusts the foreign one alone. The machine of
the gate is a machine of UEFI with `grub_efi`, whose GRUB embeds the public key of the card of
`flash_rescue` and checks every file it reads. The gate builds its GRUB once without the
signature, signs it with the key `second` through `sbsign`, and states that image and both
certificates through the adapter `uefi_image` of `system.startup.signature`, so the bootloader
installs the signed image after it compared its content and verified it. Before the start, every
kernel on the disk is signed with the key `second`, as the signature of `cymenixos boot` does with
the `signer` of the signature, since the firmware checks the kernel GRUB loads as well, and then
every boot file is signed with the key of the card.

The first boot starts OVMF with `own.fd` and fails unless the console shows the login prompt, so
the firmware ran the signed GRUB and GRUB ran the signed kernel. The second boot starts the same
disk with `foreign.fd` and fails unless the firmware refuses the image with `Access Denied`.
