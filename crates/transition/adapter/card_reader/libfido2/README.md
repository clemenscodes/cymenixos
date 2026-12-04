# libfido2

The adapter `libfido2` of the port `CardReader` of the family `transition`: it asks the cards of
FIDO2 plugged into the client through the programs of libfido2. `fido2-token -L` lists them, and
for every card `fido2-assert -G -r -h` asks the hmac-secret of the resident credential of the
relying party for the salt of the challenge, with a client data hash of 32 zero bytes, since the
assertion only serves its hmac-secret; the sixth line of every assertion is that secret. A card
that does not answer is skipped. `fido2-cred -M -r -h` makes the resident credential with the
hmac-secret on the first card, for the user `owner`. Before every request it asks the person on
standard error to touch the card.
