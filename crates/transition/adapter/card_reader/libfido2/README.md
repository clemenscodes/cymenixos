# libfido2

The adapter `libfido2` of the port `CardReader` of the family `transition`: it asks the cards of
FIDO2 of the owner through the programs of libfido2, the cards plugged into this machine and the
cards plugged into every machine that forwards its cards here.

## The cards here

`fido2-token -L` lists the cards plugged into this machine, and the adapter asks every card at the
same time, one thread for each card, for the hmac-secret of the resident credential of the relying
party for the salt of the challenge. It speaks CTAP2 to the card itself, over its device of hidraw:
it opens a channel of CTAPHID with `INIT`, takes the key of the card from `authenticatorClientPIN`
`getKeyAgreement` of the PIN protocol 1, derives the shared secret, the SHA-256 of the coordinate x
of ECDH of P-256 with an ephemeral key, encrypts the salts with AES-256 in CBC with a zero vector,
authenticates them with the first 16 bytes of their HMAC-SHA256, sends `authenticatorGetAssertion`
with a client data hash of 32 zero bytes, no allowed credential and the presence of the account, and
decrypts the hmac-secret from the extensions of the authenticator data, so no program of libfido2
asks for it. A secret is the hmac-secret in base64, as `fido2-assert` printed it, so every key and
every fingerprint stays the same. So the owner touches the cards in any order, and a card that is not
touched ends its own assertion once its window for the touch closes. A card that does not answer is
skipped. With the gathering `Race`, the first card that yields a secret ends the assertions of every
other card: the adapter sends `CANCEL` on the channel of each, so the card stops waiting for its
touch and stops blinking at once, since any one card opens the disks. With `Collection` the adapter
waits for every card and takes the secret of each.
A card that keeps no credential of the relying party answers `FIDO_ERR_NO_CREDENTIALS` at once,
without a touch: where the absence of the request is `Creation`, the adapter makes the credential on
every such card, one card after another, since each asks for its PIN, and then asks those cards
again, and where it is `Omission`, it skips the card. A card that keeps the credential answers the
assertion and keeps it: `fido2-cred -M -r -h`, which makes the resident credential with the
hmac-secret for the user `owner` and replaces a credential of the same relying party, runs only on a
card that keeps none, so a deployment that runs again derives the same keys from the same cards. The
request for a credential is the request for a secret with the salt of 32 zero bytes, the absence
`Creation` and the gathering `Collection`, and it fails only where no card keeps the credential
afterwards. A card whose credential cannot be made is named in a line `error:` while another card
answers, and the error of every card is the error of the request where none answers.
Before every request it names on standard error the FIDO2 of the card, its product as `fido2-token
-L` lists it and its device, the request with its relying party, and whether it asks for the FIDO2
PIN, not the PIV PIN, which the making of a credential does and the reading of an hmac-secret does
not, and asks for the touch.

`fido2-cred` reads the FIDO2 PIN from the terminal of the request where `/dev/tty` opens. Where it
does not, as in a session of SSH without a terminal, `fido2-cred` reads the PIN from its standard
input once it prints its prompt `Enter PIN`, and the adapter then asks the port `PassphraseSource`
for it, the pinentry of the machine, and writes it there, so the PIN is typed where the card is.

## Every machine

With the reach `Here`, the request `cymenixos card secret` or `cymenixos card credential`, the
adapter asks the cards here alone. Where its standard input is no terminal, as in a session of SSH,
it ends its whole process group, every program of libfido2 and every pinentry with it, once that
input ends, so a client that gives up a race stops the request it started.

With the reach `Everywhere`, every other request, the adapter races the cards here against the cards
of every machine that forwards its cards to this one: a machine is every name below
`$XDG_RUNTIME_DIR/gnupg-remote` whose `S.gpg-agent` is a socket and every name below
`$XDG_RUNTIME_DIR/p11-kit-remote` whose `pkcs11` is a socket, the sockets that the session of the
account on that machine forwards while it reaches this one. The adapter reaches the machine as `ssh
<name>`, the name of the directory as the host, with `BatchMode=yes`, the configuration of SSH of
the account and the account it names, and runs `cymenixos card secret --relying-party <relying party>
--salt <salt>`, with `--creation` where the absence is `Creation` and `--collection` where the
gathering is `Collection`, or `cymenixos card credential
--relying-party <relying party>` there, which needs `cymenixos` in the path of that session. A word
of such a request that the shell would split or expand, anything beside letters, digits and `+/=._:-@`,
is an error, since the request reaches the machine unquoted. The machine prints every secret on a
line `cymenixos: secret <secret>`.

The cards here answer in a thread of the request itself, so `fido2-cred` keeps the terminal of the
account. With the gathering `Race`, which the unlocking uses, the first place that yields at least
one secret wins. The adapter then stops the others: it
sends `SIGTERM` to every program of libfido2 it runs here and stops every request of the port
`PassphraseSource` that still waits for a PIN here, and it closes the standard input of every
session of SSH that has not ended, which ends the request on that machine. With the gathering
`Collection`, which the enrollment, the deployment and the admission use, and for every request for
a credential, it waits for every place and takes the secrets of every place that answers, in the
order of the places and each secret once, so every card reachable from the owner receives the
credential and yields its key. Where only the cards here are reachable, nothing races. Where no
place answers, the error names every place.

A request for secrets may receive routes, such as the route of a deployment to its system in memory,
whose session admits root alone with known hosts of its own. Every route is a place of its own after
the machines, named by its `name`, which replaces a machine of the same name, and the adapter runs
the request there as the `program` of the route with its `arguments` and the words of the request,
in place of `ssh <name>`, so FIDO2 reaches the keys plugged into that host over the session that
reaches it.

## Two salts in one touch

`try_read_secret_pairs` asks a card for the hmac-secret of the salt of a factor and the salt of the
sealing together: it joins both salts of 32 bytes into one salt of 64 bytes, which the card
answers with one touch as two secrets of 32 bytes, races every place as a request for secrets does,
also through `cymenixos card secret --salt <joined salt>` on another machine, and splits each answer
into the secret of the factor and the sealing secret, each in base64 with its padding, as the
initramfs reads them. The secret of the factor is the secret the salt alone yields, so its
fingerprint and the keys of the disks stay the same.

A place without a card of FIDO2 waits for one: where `fido2-token -L` lists no card, the request
prints `cymenixos: FIDO2 here: waiting for a card` once and lists the cards again every second,
until a card appears or another place wins the race, which stops it and cancels the request of
every card here that still waits for its touch.
