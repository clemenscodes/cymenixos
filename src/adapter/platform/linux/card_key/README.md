# Card key

The part `card_key` of the platform Linux: the shell an early start runs to derive the keys of a
passphrase and the cards of FIDO2 that answer it, which the unlocking `cryptsetup` and the
bootloader `linux_unlocker` both run, so both derive the same key. `challenge_text` writes one line
per card, its relying party and its salt. `text` defines `card_devices`, which waits up to a minute
for a card among the devices of hidraw, and `card_keys`, which asks every card for the hmac-secret
of every line of the `challenge_file` and prints, for every secret, the SHA-256 in hexadecimal of
the passphrase it receives as its argument, a newline and the secret in base64, and, where a
`firmware_image` is named, a newline and the SHA-256 in hexadecimal of that image, which it reads
once before. A firmware that cannot be read leaves its digest empty, so no key derives and the
console names the image. `subject` is the name the console asks the touch for.
