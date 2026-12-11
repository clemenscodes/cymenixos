# PKCS#11

The adapter `pkcs11` of the port `SecretDecryption` of `transition_application`: a file of age,
encrypted for the keys of age in the slots of PIV of the cards of the person, such as the copy of
the passphrase of the disks of a machine its declaration names, decrypted with whichever card of the
person answers first, plugged into this machine or into any machine that forwards its card here. The
secret is the content of the file, byte for byte.

It decrypts the stanza `piv-p256` of `age-plugin-yubikey` itself, without the plugin and without
PC/SC: the stanza names the tag of the recipient, the first four bytes of the SHA-256 of its
compressed point, and the compressed point of an ephemeral key. The card derives the shared secret
of its key and that point through `C_DeriveKey` with `CKM_ECDH1_DERIVE`, HKDF with SHA-256, the
ephemeral point and the recipient as the salt and `piv-p256` as the label derives the key that
unwraps the file key with ChaCha20-Poly1305, and the crate `age` decrypts the rest of the file with
that file key, armored or not. A test decrypts a file that the real plugin encrypted for a key whose
scalar the test knows.

Every card races, as the signature of the boot does: the card plugged in here through the module
that `PKCS11_MODULE` names, `libykcs11` of yubico-piv-tool, and every card forwarded below
`$XDG_RUNTIME_DIR/p11-kit-remote/<machine>/pkcs11` through the module that `PKCS11_CLIENT_MODULE`
names, `p11-kit-client.so`, each in a worker of its own, the program itself as `cymenixos card
decryption <file> --place <place>`, where the place is `here` or the name of the machine, since
p11-kit reads the socket of its server from `P11_KIT_SERVER_ADDRESS` once per process. A worker
finds the key whose tag the file names among the public keys of every token without a PIN, so a
machine whose card keeps no such key ends without a prompt. Only then it asks for the PIV PIN,
through the port `PassphraseSource` with `CARD_AGENT_SOCKET` set to the agent of GnuPG of the
machine of the card, `$XDG_RUNTIME_DIR/gnupg/S.gpg-agent` for the card here and
`$XDG_RUNTIME_DIR/gnupg-remote/<machine>/S.gpg-agent` for a forwarded one, so the prompt appears on
the screen next to the card, logs in, and lets the card derive, which asks for its touch. A card
that times out waiting for its touch fails the derivation with `CKR_FUNCTION_FAILED` after the
prompt; its worker prompts again and asks the same card up to three more times before the card
fails, so a touch that came too late does not end the race of that card. The first
worker that prints the secret wins; every other worker runs in a process group of its own, which
then receives `SIGTERM`, so its request for the PIN ends and the agent closes its prompt. Where no
worker decrypts, the error names every place that raced.
