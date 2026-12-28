# PKCS#11

The adapter `pkcs11` of the port `SecretDecryption` of `transition_application`: a file of age,
encrypted for the keys of age in the slots of PIV of the cards of the owner, such as the copy of
the passphrase of the disks of a machine its declaration names, decrypted with whichever card of the
account answers first, plugged into this machine or into any machine that forwards its card here. The
secret is the content of the file, byte for byte.

It decrypts the stanza `piv-p256` of `age-plugin-yubikey` itself, without the plugin and without
PC/SC: the stanza names the tag of the recipient, the first four bytes of the SHA-256 of its
compressed point, and the compressed point of an ephemeral key. The card derives the shared secret
of its key and that point through `C_DeriveKey` with `CKM_ECDH1_DERIVE`, HKDF with SHA-256, the
ephemeral point and the recipient as the salt and `piv-p256` as the label derives the key that
unwraps the file key with ChaCha20-Poly1305, and the crate `age` decrypts the rest of the file with
that file key, armored or not. A test decrypts a file that the real plugin encrypted for a key whose
scalar the test knows.

A file of `sops` in JSON is no file of age: its metadata `sops.age` names, for every recipient,
the key of the document as a file of age of its own in `enc`, and the adapter tries each of them
with the key of the card, so it yields the key of the document, 32 bytes, which the adapter `sops`
of the port `SecretExtraction` opens the values with. The reach `Identity` decrypts a file of either
kind with the keys of age of a file of identities instead of a card, for a machine without one,
such as a gate. Every secret is bytes, so a key that is no text passes unchanged.

A request states its purpose, such as `the sealed keys of oro`, beside its files, and every line
a card prints for it names that purpose and nothing else: the race, `cymenixos: PIV of the card
here, the card in nani race for <purpose>`, the request for the PIN, `PIN of the PIV of <location> for
<purpose>`, the request for the touch, `cymenixos: PIV of <location>: touch for <purpose>`, and once
the race has a winner, the one line `cymenixos: <location> decrypted <purpose>`. No line lists the
files of the request or names a path of the store. A request without a purpose names its file
without its directory and the digest of the store.

Every card races, as the signature of the boot does: the card plugged in here through the module
that `PKCS11_MODULE` names, `libykcs11` of yubico-piv-tool, and every card forwarded below
`$XDG_RUNTIME_DIR/p11-kit-remote/<machine>/pkcs11` that accepts a connection, so a socket a session
left behind when it ended makes no location, through the module that `PKCS11_CLIENT_MODULE`
names, `p11-kit-client.so`, each in a worker of its own, the program itself as `cymenixos card
decryption <file> --location <location> --purpose <purpose>`, where the location is `here` or the name of the machine, since
p11-kit reads the socket of its server from `P11_KIT_SERVER_ADDRESS` once per process. Before the
workers start, the client sends `SCD KILLSCD` to the agent of GnuPG of every location, as the account
of `SUDO_UID` and `SUDO_GID` where it runs as root, since an agent refuses a client of another
account, because the scdaemon of an agent retains its card for itself and the module would find it
taken; a location without an agent is skipped, and an agent that refuses is named. A worker
finds the key whose tag the file names among the public keys of every token without a PIN, so a
machine whose card retains no such key ends without a prompt. Only then it asks for the PIV PIN,
through the port `PassphraseSource` with `CARD_AGENT_SOCKET` set to the agent of GnuPG of the
machine of the card, `$XDG_RUNTIME_DIR/gnupg/S.gpg-agent` for the card here and
`$XDG_RUNTIME_DIR/gnupg-remote/<machine>/S.gpg-agent` for a forwarded one, so the prompt appears on
the screen next to the card, logs in, and lets the card derive, which asks for its touch. A card
that times out waiting for its touch fails the derivation with `CKR_FUNCTION_FAILED` after the
prompt; its worker prompts again and asks the same card up to three more times before the card
fails, so a touch that came too late does not end the race of that card. Every worker writes its messages to a pipe, and the client prints each of
them as a whole line as soon as the line is complete, so the messages of the workers never run
into each other while the request for a touch still appears at once. The first
worker that prints the secret wins; every other worker runs in a process group of its own, which
then receives `SIGTERM`, so its request for the PIN ends and the agent closes its prompt. Where no
worker decrypts, the error names every location that raced.

The recipients of the cards come from the same locations. In the race, every location runs a worker,
`cymenixos card recipients --location <location>`, and every worker opens its card read-only, without a
PIN, and prints a line `<serial> <recipient>` for every public key of elliptic curve in a retired
slot of PIV, whose identifier of PKCS#11 is 5 to 24, the slots of `age-plugin-yubikey`. The
recipient is the compressed point of that key in Bech32 after `age1yubikey`, and the serial is
that of the token. The race prints the messages of every worker as they arrive,
notes every location whose worker fails, retains every recipient once, and ends as its request needs,
as the paragraph below states. With an identity file, the recipients are the public keys of its
identities, each with the serial `identity`.

No location delays the end of a race, and no location is skipped for its silence. A worker whose location has no card
yet prints `cymenixos: <location>: waiting for a card` once and waits until a card appears there, so a
card plugged in only once the request is on the screen joins the race and can win. The locations run in
parallel, the race of the recipients names once every location it waits on, `cymenixos: waiting for a
card here, in nani, in oro`, and a request ends as soon as the cards that answered give it what it
needs: a decryption with the first card that decrypts, a request for the recipients with the first
location whose cards name any, and a reseal once the recipients cover every card its files name. At
that moment the worker of every other location is stopped, its process group receives `SIGTERM`, and
nothing waits on it any more.

Every card of one location races too. A worker reads the public keys of every token of its location
without a PIN and takes every token that retains a key of a file of the request; it asks for the PIV
PIN once for its location and logs in with it on the first of those tokens. Where that token refuses
the PIN, the worker asks again, and the prompt says the PIN was wrong and whether the card has
fewer tries left or one try alone, as the flags of the token state; a locked token ends the worker
with the error that only its PUK unlocks it. Only a PIN the first token accepted reaches the other
tokens, and a token that refuses it stays out of the race, so no card ever spends a try on a PIN
another card refused. Then every token decrypts every file in a thread of its own, the first token
that decrypts them all wins, and the worker ends with its answer, which ends the threads of every
other token and closes their cards. Each card asks for its touch once,
`cymenixos: PIV of <location>: touch for <purpose>`, however many files it opens, since its policy of
the touch caches the touch. While the cards wait for it, a window of the port `CardNotice` reads
`After the PIN, touch <location> for <purpose>.` and that a single touch of one blinking card opens all
of it; it opens together with the request for the PIN, so it is there before a card blinks, and it
closes once the worker has its answer.

A location whose module of PKCS#11 does not start, such as `CKR_DEVICE_ERROR` from a forwarded socket
of p11-kit whose far side has no card, or whose module lists no token, waits for a card exactly as
a location without a card does, and names the cause once. A worker whose standard input is a pipe
ends its whole process group once that pipe closes, and the race retains the pipe of every worker
until it ends, so no worker outlives its race, whether the race ended with a winner, with an error
or because the request itself ended.
