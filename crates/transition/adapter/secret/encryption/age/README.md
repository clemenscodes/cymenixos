# Age

The adapter `age` of the port `SecretEncryption` of `transition_application`: a secret, such as
the passphrase the owner types once for the disks of a machine or a key of a machine, encrypted
with the crate `age` as an armored file of age for every recipient it receives into the file it
names, which a file of the machine repository then is, so `cymenixos deploy` and the start of a
machine decrypt it. The encryption needs no card and no plugin, since a recipient is a public key.
It names the encrypted file of a secret path by adding `.age`, so a split of secrets writes
`<directory>/<name>.age`.

A recipient is either a recipient of X25519, `age1...`, or the key of age in a slot of PIV of a
card, `age1yubikey1...`, the compressed point of P-256 in Bech32, for which the adapter writes the
stanza `piv-p256` of `age-plugin-yubikey` itself: the tag, the first four bytes of the SHA-256 of
the point, and the compressed point of an ephemeral key, whose shared secret with the point of the
card derives, through HKDF with SHA-256, the ephemeral point and the point of the card as the salt
and `piv-p256` as the label, the key that wraps the file key with ChaCha20-Poly1305. The adapter
`pkcs11` of the port `SecretDecryption` unwraps exactly that stanza with the card. The plaintext
passes from the memory of the command into the encryption alone, and the encrypted file replaces
the file of its name atomically: the adapter writes `<file>.<process>.partial` beside it, with the
permissions of the file it replaces, and renames it over the file only once it is complete.

A sealing key is the key the start of a machine derives from its passphrase and the second
hmac-secret of the touch of its card, 64 hexadecimal digits, as the unlocking `cryptsetup` retains it
in the keyring of the kernel. Its identity is the identity of age of X25519 whose 32 bytes of the
scalar are the bytes of those digits, `AGE-SECRET-KEY-1...`, the Bech32 of those bytes in upper
case, and its recipient is the recipient `age1...` that `age` derives from that identity. So the
recipient that `cymenixos card sealing` prints opens with the identity the start derives, and a
newline after the digits, as the keyring returns them, changes nothing.

The coverage of a file of age names which of the given recipients the file names and every
recipient of the file that none of them covers: a stanza `piv-p256` is covered by the recipient of
a card whose tag it names, every stanza of X25519, which never names its recipient, takes one of the
given recipients of X25519 in their order, a stanza of grease that the crate `age` adds is no
recipient, and every other stanza, such as `scrypt` or that of another plugin, is never covered.
