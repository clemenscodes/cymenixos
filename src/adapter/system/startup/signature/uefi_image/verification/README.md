# Verification of uefi_image

The part `verification` of the adapter `uefi_image`: what an image that starts without the store
needs to check the detached signatures that the program `boot-signature` of the part `signing`
writes. Its `text` defines `verified`, which imports the public keys of the directory of its second
argument into a keyring below `/tmp/signature` once and verifies the signature `<file>.sig` of the
file of its first argument with them, printing the reason of gpg where it fails, and its `programs` is `gpg` of a minimal GnuPG, linked
statically through `early_program` of the platform.
