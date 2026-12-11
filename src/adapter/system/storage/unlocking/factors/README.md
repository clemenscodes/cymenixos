# Factors

The port `system.storage.unlocking.factors.(factor)`: a factor of the unlocking, an entry with its
adapter, such as a passphrase or a key file. Its interface states the key it yields, typed on the
`console` by a person or read from a `file` at its path in the initramfs, with the `source` of
that file on the machine, which a writer of a disk fills with the key of the first start, or
answered by a `card` of FIDO2 for its `relying_party` and its `salt`, with the
`card_fingerprints` of the cards it names.
