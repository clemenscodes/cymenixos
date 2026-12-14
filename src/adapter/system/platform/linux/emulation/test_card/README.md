# Test card

The replacement of the card of the owner in a check: a key of OpenPGP of RSA without a passphrase,
which the build generates, `card_public.gpg`, the public key that the GRUB of the flash of a machine
in QEMU trusts, and `card_secret.asc`, its secret key, with which `boot_signing` signs the boot
files and the writer of the flash signs the files of the rescue, as the card does on the machine.
GRUB checks signatures of RSA and DSA alone, so the key is RSA.
