# Tests of uefi_image

The cases of the adapter `uefi_image`: its interface states the image, the certificates and the keys
of Secure Boot, the program that signs programs of EFI only with a signer and the program that signs
boot files only with the hardware tokens, which it reads from their port and without which a
signature with the hardware tokens is refused, and the verification of an image without the store
through `gpg`.
