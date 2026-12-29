# Signature

The port `system.startup.signature`, an `Option`: the signature of the start, Secure Boot and the
signatures of the boot files. Its interface states the `image`, the program the firmware of UEFI
starts as its owner signed it with the key of the database of the firmware, none before the first
signature, and the `certificates` of the keys of the database, every one of them in `db`, so any card
of the owner signs. The bootloader starts that image instead of its own and refuses an image whose
content differs from its own program, so a change of the bootloader waits for a new signature. The
keys never enter a machine or the store: they stay in the slots of PIV of the cards, and the signed
image is public.

The interface also states the keys of Secure Boot of the firmware: the SHA-256 `digests` that join
the `certificates` in `db`, the `exchange_keys` of `KEK` and the `platform_key` of `PK`, which a
bootloader writes into the firmware while it is in Setup Mode. `platform_update` is the update of `PK` that
the key of `platform_key` itself signed, none where the bootloader may write `PK` without its signature.

Its `signing` states the programs that sign, so no bootloader knows a card or a tool of signing:
`image`, none without a signer, the program that signs every program of EFI among the files of its
arguments that the certificates do not verify yet, and `file`, the program that writes a detached
signature beside every file below the directories of its arguments, after the options `--signer`,
`--public-key` and `--exclusion`, for a bootloader that checks the signatures of its boot files.
Its `verification`, none by default, states what an image that starts without the store needs to
check such a signature: the `text` of the shell that defines `verified`, which verifies the file of
its first argument with the public keys in the directory of its second argument, and the `programs`
that text calls, linked statically, which the image writes at `/bin` by their names.
