# libfido2

The adapter `libfido2` of the port `CardReader` of the family `transition`: it asks the cards of
FIDO2 plugged into the client through the programs of libfido2. `fido2-token -L` lists them, and
for every card `fido2-assert -G -r -h` asks the hmac-secret of the resident credential of the
relying party for the salt of the challenge, with a client data hash of 32 zero bytes, since the
assertion only serves its hmac-secret; the sixth line of every assertion is that secret. A card
that does not answer is skipped. A card that keeps no credential of the relying party answers
`FIDO_ERR_NO_CREDENTIALS` at once, without a touch: where the absence of the request is `Creation`,
the adapter makes the credential on that card and asks it again, and where it is `Omission`, it
skips the card. `fido2-cred -M -r -h` makes the resident credential with the hmac-secret, for the
user `owner`, on every card plugged in, which replaces a credential of the same relying party a
card already keeps. Before every request it names on standard error the FIDO2 of the card, its
product as `fido2-token -L` lists it and its device, the request with its relying party, and
whether it asks for the FIDO2 PIN, not the PIV PIN, which the making of a credential does and the
reading of an hmac-secret does not, and asks for the touch.
