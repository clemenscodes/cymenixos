# Signature

The port `system.startup.signature`, an `Option`: Secure Boot, the signature of the program the
firmware of UEFI starts. Its interface states the `image`, the program as its owner signed it with
the key of the database of the firmware, none before the first signature, and the `certificates`
of the keys of the database, every one of them in `db`, so any card of the owner signs. The
bootloader starts that image in place of its own and refuses an image whose content differs from
its own program, so a change of the bootloader waits for a new signature. The keys never enter a
machine or the store: they stay in the slots of PIV of the cards, and the signed image is public.
