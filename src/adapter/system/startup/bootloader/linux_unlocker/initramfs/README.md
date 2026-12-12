# Initramfs of the unlocker

The part `initramfs` of the adapter `linux_unlocker`: an archive of cpio compressed with xz, so it
fits the flash, whose `/init` is the unlocker the README of the adapter describes, with the static
programs of the part `tools`, the challenge of the cards of the enrollment, and, where boot files
are signed, the keyring of their public keys at `/etc/unlocker/keyring.gpg`.
