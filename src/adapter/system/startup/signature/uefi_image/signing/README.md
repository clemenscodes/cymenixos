# Signing of uefi_image

The part `signing` of the adapter `uefi_image`, the programs that sign the start, so no bootloader
knows a key or a token. It takes the `signer` and the `certificates` of the adapter and
`token_signature`, none without the hardware tokens, otherwise the `image_programs` and the
`file_programs` that the hardware tokens of the flavors state, and yields two programs.

`token_signature.certificates`, where it is stated, names the certificates whose tokens may sign. Every
`image_program` receives them with `--certificate` and asks no other token.

`image`, the program `efi-signature`, none without a signer, signs every program of EFI among the
files it receives as its arguments, a file that starts with `MZ`, so the firmware starts it under
Secure Boot. It passes over every program that the certificate of the signer or one of the
`certificates` already verifies with `sbverify`, so a kernel another authority signed, such as the
kernel of CachyOS for EAC that the CachyOS EAC CA signed, retains that signature alone and is never
signed again. Without the hardware tokens it signs every pending program with `sbsign`, the key and
the certificate of the signer and its engine. With them it hands every pending program and the key
of the signer to the `image_program` of each hardware token in turn, until one signed them, and
ends with an error where none did.

`file`, the program `boot-signature`, none without the hardware tokens, hands its arguments, the
options `--signer`, `--public-key` and `--exclusion` and the directories, to the `file_program` of
each hardware token in turn, until one ends without an error, and ends with an error where none
did.
