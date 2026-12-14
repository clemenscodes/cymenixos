# Enrollment

The keys of Secure Boot of the firmware as the signature of the start declares them, the part of
the menu of GRUB for a firmware of UEFI. Its invocation of the program `key-enrollment` in the phase
`signature` writes them only while the firmware is in Setup Mode, which the variable `SetupMode` of the
firmware states and which only the owner reaches by deleting the keys in the setup of the firmware:
first `db`, the certificates of the signature and the SHA-256 `digests`, such as the digest of the
driver of the option ROM of a graphics card that the firmware measures into PCR 2, then `KEK`, the
`exchange_keys`, and `PK`, the `platform_key`, last, since writing it ends Setup Mode. Outside of
Setup Mode the program writes nothing, so it never replaces keys the owner did not release. Every list
is an EFI signature list built from the declaration: `cert-to-efi-sig-list` of efitools turns each
certificate into one, and each digest becomes one entry of the type `EFI_CERT_SHA256_GUID`, all
with one owner, in `certificate_list`, `digest_list` and `signature_database` beside it, and
`efi-updatevar` writes each list as a whole. A firmware
such as the AMI of MSI refuses a list without the header `EFI_VARIABLE_AUTHENTICATION_2` even in
Setup Mode, while it checks no signature of `db` and `KEK` there, so the program wraps every list with
`sign-efi-sig-list` in that header, with the current time and the signature of a key it creates in
`/run` for this run alone and shreds right after. A variable whose data is the declared list stays, and
before it replaces any other existing one, the program lifts the immutable flag of efivarfs from its
file with `chattr -i`. Without a `platform_key` the part
has no invocation.
