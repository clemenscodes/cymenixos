# Enrollment

The keys of Secure Boot of the firmware as the signature of the start declares them, the part of
the menu of GRUB for a firmware of UEFI. Its invocation of the program `key-enrollment` in the phase
`signature` writes them only while the firmware is in Setup Mode, which the variable `SetupMode` of the
firmware states and which only the owner reaches by deleting the keys in the setup of the firmware:
first `db`, the certificates of the signature and the SHA-256 `digests`, such as the digest of the
driver of the option ROM of a graphics card, then `KEK`, the `exchange_keys`, and `PK`, the
`platform_key`, last, since writing it ends Setup Mode. Outside of Setup Mode the keys are in already
and the program ends without an error. Without a `platform_key` the part has no invocation.

`key-enrollment <db> <KEK> <PK> <loader> <certificate>...` takes the lists it writes, the loader the
firmware starts, or an empty text, and the certificates of `db` that may have signed it.

## What it proves before it writes

It writes nothing and names the reason where

- no certificate of `db` verifies the loader, since the firmware would refuse its own start,
- `db` lacks the digest of a driver that the firmware measured into PCR 2 at this start, since a graphics card would
  show no picture before Linux. `driver_digests` reads them from the event log of the TPM. A digest is valid for
  one version of a ROM, so an update of the firmware of a card needs its new digest in `db` first,
- the firmware offers no such log,
- the firmware has the declared `PK` already and still states Setup Mode, or
- the variable `SecureBootSetup` of a firmware of AMI says that it installs the keys of its vendor in Setup Mode.

## The writes

Every list is an EFI signature list built from the declaration: `cert-to-efi-sig-list` of efitools turns
each certificate into one, and each digest becomes one entry of the type `EFI_CERT_SHA256_GUID`, all
with one owner, in `certificate_list`, `digest_list` and `signature_database` beside it. A firmware
such as the AMI of MSI refuses a list without the header `EFI_VARIABLE_AUTHENTICATION_2` even in
Setup Mode, while it checks no signature of `db` and `KEK` there, so the program wraps every list with
`sign-efi-sig-list` in that header, with the current time and the signature of a key it creates in
`/run` for this run alone and shreds right after. A firmware may demand that `PK` is signed by its own key even in
Setup Mode, so the `platform_update`, where it is stated, is written as it is, checked by `platform_update` while the
machine is built.

The program writes a variable in one piece into its file of efivarfs, since the firmware takes no part of one, and
lifts the immutable flag of an existing file with `chattr -i` before. A variable whose data is the declared list stays. It reads `db` and `KEK` back before it writes `PK`, and
`PK` after it, and ends with an error where the firmware states other data.

## The firmware of ASUS

Of the firmware 1203 of the ROG Crosshair X870E Hero, which accepts all three writes:

- `SecureBoot` is 1 only while a `PK` is present and `OS Type` is `Windows UEFI mode`. With that setting and without
  keys the machine starts everything, and Secure Boot is active at the first start after `PK` is written.
- `Clear Secure Boot Keys` is available only while `Secure Boot Mode` is `Custom`.
- `Factory Key Provision`, the third byte of the variable `SecureBootSetup`, installs the keys of the vendor in Setup
  Mode. The form hides it. Its default is on, as is `Windows UEFI mode` the default of `OS Type`.
- `SetupMode` stays 1 after `PK` is written and becomes 0 at the next start. So the written keys count once they are read
  back equal.
- So a firmware that lost its variables starts with the keys of the vendor and refuses the loader. `OS Type` set to
  `Other OS` starts the machine again.
