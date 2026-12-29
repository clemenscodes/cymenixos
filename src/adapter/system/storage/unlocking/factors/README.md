# Factors

The port `system.storage.unlocking.factors.(factor)`: a factor of the unlocking, an entry with its
adapter, such as a passphrase or a key file. Its interface states the key it yields, typed on the
`console` by an account or read from a `file` at its path in the initramfs, with the `source` of
that file on the machine, which a writer of a disk fills with the key of the first start, or
answered by a `card` of FIDO2 for its `relying_party` and its `salt`, with the
`card_fingerprints` of the cards it names and its `sealing`, or read from the `firmware`, with the
`source` of its image and its `measurement`, the text of a script for the POSIX shell that receives
the path of an image and prints its digest, and the
`modules` of the kernel an initramfs loads to reach it. The `sealing` of a card, none by default,
states the `salt` of the second secret the card answers in the same touch, from which the unlocking
derives the key of the sealing of the secrets of the machine, and the `recipients`, the recipient
of age that the key of each named card yields, by the name of the card.

A factor whose key a device answers states its `assertion`, none by default: the `challenge` it
asks the device, the `text` of the shell that defines `card_secrets`, which prints every secret of
the devices that answer the file of a challenge, one line for each device with the secret of the
unlocking and, where the factor states a `sealing`, the secret of the sealing after a space, both
from one touch, the `contents`, the programs the initramfs of the
machine contains for that text, and the `programs`, the same programs linked statically for an
image that starts without the store, each written at `/bin` by its name. Its `kernel`, empty by
default, states the `options` the kernel of such an image builds in to reach the factor. So the
unlocking derives a key from a card without knowing the kind of the card.
