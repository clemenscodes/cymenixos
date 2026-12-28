# libfido2

The adapter `libfido2` of the port `CardReader` of the family `transition`: it asks the cards of
FIDO2 of the owner through libfido2, the cards plugged into this machine and the
cards plugged into every machine that forwards its cards here.

## The cards here

`fido2-token -L` lists the cards plugged into this machine, and the adapter asks every card at the
same time, one thread for each card, for the hmac-secret of every resident credential of the relying
party for the salt of the challenge, through the crate `fido_device`, which calls libfido2 itself
and retains every `unsafe` in its own repository, so no crate of this tree contains one. The request has a
client data hash of 32 zero bytes, no allowed credential and the salt of the challenge, one salt of
32 bytes or two joined salts of 64 bytes, as `fido2-assert -G -r -h` sent it, and a secret is the
hmac-secret in base64, as `fido2-assert` printed it, so every key and every fingerprint stays the
same. So the owner touches the cards in any order. A card that cannot be opened or does not answer is
skipped. Every card that waits for its touch is registered while it waits, and once the race is
decided the adapter cancels every one of them with `fido_dev_cancel` of libfido2, which sends the
cancel of CTAP over the channel of the request, so the card stops waiting and stops blinking at
once, as a program of libfido2 that is merely killed never does: with the gathering `Race` once the
first card yields a secret, and at a location in the race of another machine once that machine closes
the standard input of the location, before the location ends. With `Collection` the adapter waits for
every card and takes the secret of each.
A card that retains no credential of the relying party answers `FIDO_ERR_NO_CREDENTIALS` at once,
without a touch: where the absence of the request is `Creation`, the adapter makes the credential on
every such card, one card after another, since each asks for its PIN, and then asks those cards
again, and where it is `Omission`, it skips the card. A card that retains the credential answers the
assertion and retains it: `fido2-cred -M -r -h`, which makes the resident credential with the
hmac-secret for the user `owner` and replaces a credential of the same relying party, runs only on a
card that retains none, so a deployment that runs again derives the same keys from the same cards. The
request for a credential is the request for a secret with the salt of 32 zero bytes, the absence
`Creation` and the gathering `Collection`, and it fails only where no card retains the credential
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
Where the card refuses that PIN with `FIDO_ERR_PIN_INVALID`, the adapter asks again, and the prompt
says that the PIN was wrong and that every wrong PIN costs the card a try; a blocked PIN ends the
request with its error.

## Every machine

With the reach `Here`, the request `cymenixos card secret` or `cymenixos card credential`, the
adapter asks the cards here alone. Where its standard input is no terminal, as in a session of SSH,
it ends its whole process group, every program of libfido2 and every pinentry with it, once that
input ends, so a client that gives up a race stops the request it started.

With the reach `Everywhere`, every other request, the adapter races the cards here against the cards
of every machine that forwards its cards to this one: a machine is every name below
`$XDG_RUNTIME_DIR/gnupg-remote` whose `S.gpg-agent` and every name below
`$XDG_RUNTIME_DIR/p11-kit-remote` whose `pkcs11` is a socket that accepts a connection, the sockets
that the session of the account on that machine forwards while it reaches this one. A socket that a
session left behind when it ended accepts none, so it makes no location. The adapter reaches the
machine as `ssh <name>`, the name of the directory as the host, with `BatchMode=yes`, the
configuration of SSH of the account and the account it names, but with `ClearAllForwardings=yes`,
so the request never binds a forwarding of that configuration on the other machine, and runs
`cymenixos card secret --relying-party <relying party>
--salt <salt>`, with `--creation` where the absence is `Creation` and `--collection` where the
gathering is `Collection`, or `cymenixos card credential
--relying-party <relying party>` there, which needs `cymenixos` in the path of that session. A word
of such a request that the shell would split or expand, anything beside letters, digits and `+/=._:-@`,
is an error, since the request reaches the machine unquoted. The machine prints every secret on a
line `cymenixos: secret <secret>`.

The cards here answer in a thread of the request itself, so `fido2-cred` retains the terminal of the
account. With the gathering `Race`, which the unlocking uses, the first location that yields at least
one secret wins. The adapter then stops the others: it
sends `SIGTERM` to every program of libfido2 it runs here and stops every request of the port
`PassphraseSource` that still waits for a PIN here, and it closes the standard input of every
session of SSH that has not ended, which ends the request on that machine. With the gathering
`Collection`, which the enrollment, the deployment and the admission use, and for every request for
a credential, it waits for every location and takes the secrets of every location that answers, in the
order of the locations and each secret once, so every card reachable from the owner receives the
credential and yields its key. Where only the cards here are reachable, nothing races. Where no
location answers, the error names every location.

A request for secrets may receive routes, such as the route of a deployment to its system in memory,
whose session admits root alone with known hosts of its own. Every route is a location of its own after
the machines, named by its `name`, which replaces a machine of the same name, and the adapter runs
the request there as the `program` of the route with its `arguments` and the words of the request,
instead of `ssh <name>`, so FIDO2 reaches the keys plugged into that host over the session that
reaches it.

## Two salts in one touch

`try_read_secret_pairs` asks a card for the hmac-secret of the salt of a factor and the salt of the
sealing together: it joins both salts of 32 bytes into one salt of 64 bytes, which the card
answers with one touch as two secrets of 32 bytes, races every location as a request for secrets does,
also through `cymenixos card secret --salt <joined salt>` on another machine, and splits each answer
into the secret of the factor and the sealing secret, each in base64 with its padding, as the
initramfs reads them. The secret of the factor is the secret the salt alone yields, so its
fingerprint and the keys of the disks stay the same.

A location without a card of FIDO2 waits for one: where `fido2-token -L` lists no card, the request
prints `cymenixos: FIDO2 here: waiting for a card` once and lists the cards again every second,
until a card appears or another location wins the race, which stops it and cancels the request of
every card here that still waits for its touch.

## The windows of a touch

A blinking card says neither what it is for nor whether one card or every card must be touched, so
the request that races, the reach `Everywhere`, tells the owner in a window of the port
`CardNotice`, which the pinentry of every machine shows. With the gathering `Race` the window reads
`Touch ONE card for <subject>.` and that any blinking card at any machine counts; with a
`Collection` of a declared count it reads `Touch EVERY card for <subject>, one after another.` with
the cards that answered and the cards still to touch, and it is shown anew after every card that
answers; with a `Collection` without a count it asks for every plugged card. The subject is `the
disks of <relying party>` for a secret and `the new credential of <relying party>` for a credential.
The window closes once the race ends, whatever its outcome. A request with the reach `Here`, a
location in the race of another machine, shows no window, since the machine that races shows it.

## A touch that ran out

A touch that ran out reads as a refusal. A card whose touch ran out or was refused
is asked again, after a pause of a second, until the race is decided: with the gathering `Race`
until a card answered, with a `Collection` of a declared count until that many cards answered, and
at a location in the race of another machine until that machine ends the race. Only a coordinator
without a declared count takes the cards that answered once. A card without the credential of the
relying party is never asked again, and every answer replaces the former outcome of its card.

## One card, one request

`fido2-token -L` lists a card twice where `pcscd` runs: once directly, `/dev/hidraw<n>`, and once
through its smart card reader, `pcsc://slot<n>`, and both entries look alike. Where any card is
listed directly, the adapter leaves out every entry of a smart card reader, so one card receives
one request and blinks for one touch; a machine whose cards answer only through a reader, such as
over NFC, retains those.
