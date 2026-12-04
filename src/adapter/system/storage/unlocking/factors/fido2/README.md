# FIDO2

The adapter `fido2` of the port `system.storage.unlocking.factors.(factor)`: a card of FIDO2, such
as a YubiKey or a Nitrokey, that answers the hmac-secret of a resident credential of its
`relying_party`, `cymenixos` by default, for the `salt`, 32 bytes in base64 that nobody needs to
keep secret. Its interface states the key `card` with both. The card alone yields no key: the
unlocking `cryptsetup` realizes it in a conjunction with a passphrase, whose key is the SHA-256 of
the passphrase, a newline and the hmac-secret in base64, in hexadecimal. A salt that is no 32
bytes in base64 is an error at its field.
