# libfido2

The adapter `libfido2` of the port `CardReader` of the family `transition`: it asks the cards of
FIDO2 of the person through the programs of libfido2, the cards plugged into this machine and the
cards plugged into every machine that forwards its cards here.

## The cards here

`fido2-token -L` lists the cards plugged into this machine, and `fido2-assert -G -r -h` asks every
card at the same time, one program for each card, for the hmac-secret of the resident credential of
the relying party for the salt of the challenge, with a client data hash of 32 zero bytes, since the
assertion only serves its hmac-secret; the sixth line of every assertion is that secret. So the
person touches the cards in any order, and a card that is not touched ends its own assertion once
its window for the touch closes. A card that does not answer is skipped. With the gathering `Race`,
the first card that yields a secret ends the assertions of every other card, since any one card
opens the disks, and with `Collection` the adapter waits for every card and takes the secret of
each.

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
person on that machine forwards while it reaches this one. The adapter reaches the machine as `ssh
<name>`, the name of the directory as the host, with `BatchMode=yes`, the configuration of SSH of
the person and the account it names, and runs `cymenixos card secret --relying-party <relying party>
--salt <salt>`, with `--creation` where the absence is `Creation` and `--collection` where the
gathering is `Collection`, or `cymenixos card credential
--relying-party <relying party>` there, which needs `cymenixos` in the path of that session. A word
of such a request that the shell would split or expand, anything beside letters, digits and `+/=._:-@`,
is an error, since the request reaches the machine unquoted. The machine prints every secret on a
line `cymenixos: secret <secret>`.

The cards here answer in a thread of the request itself, so `fido2-cred` keeps the terminal of the
person. With the gathering `Race`, which the unlocking uses, the first place that yields at least
one secret wins. The adapter then stops the others: it
sends `SIGTERM` to every program of libfido2 it runs here and stops every request of the port
`PassphraseSource` that still waits for a PIN here, and it closes the standard input of every
session of SSH that has not ended, which ends the request on that machine. With the gathering
`Collection`, which the enrollment, the deployment and the admission use, and for every request for
a credential, it waits for every place and takes the secrets of every place that answers, in the
order of the places and each secret once, so every card reachable from the person receives the
credential and yields its key. Where only the cards here are reachable, nothing races. Where no
place answers, the error names every place.
