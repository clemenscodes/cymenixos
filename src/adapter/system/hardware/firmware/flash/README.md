# Flash

The port `system.hardware.firmware.flash`, an `Option`: the image of the flash of a machine whose
firmware its adapter builds, beside the port `platform`, which states how that firmware starts the
disk. Its one setting is `signature`, which names the `public_keys` of the cards, each a file of an
exported public key of OpenPGP that the firmware trusts alone for the files it starts, and the
`signer`, the key with which the writer signs those files, such as the fingerprint of a card.
Everything only one firmware knows, such as the name of its payload, its rescue, its menu and the
protection of its flash, is a setting of its adapter, as the README of `coreboot` states.

Its interface states the `writer`, the program that makes the image of the flash from a saved
image, outside the store, since the host key of a rescue never enters it.
