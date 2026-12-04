# Foreign code

Keys that only the gate uses and that open nothing but its machine.

- `owner_key` and `owner_key.pub` are a pair of keys of SSH of the type ed25519, the key of a card
  of the owner, which the rescue accepts for root.
- `stranger_key` and `stranger_key.pub` are a pair the rescue never accepts.
- `card_secret.asc` and `card_public.gpg` are a key of OpenPGP of the type RSA, the key of the
  card that signs the files of the rescue, and its public key, which GRUB embeds.
