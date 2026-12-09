# Card unlock

Boots an installer in QEMU with a virtual card of FIDO2, the CanoKey of QEMU, whose state lives
in a file of the gate for every boot, and with an empty disk of a target of UEFI. The target
encrypts its partition `vault` with the conjunction of the factor `passphrase` and the factor
`fido2`. The installer runs `cymenixos enroll` with the salt of the factor, which makes a resident
credential for the relying party `cymenixos` on the card through `libfido2` and derives the key of
the slot from the passphrase and the hmac-secret of the card, the SHA-256 of the passphrase, a
newline and the hmac-secret in base64, and installs the target with that key as its passphrase, so
the initramfs of the target must derive the same key as the client. The installer then opens the
vault with that key, points `/run/cymenixos/generation` at the target, as a running target would,
and sends the key and the key of a second card through `cymenixos accept`, which runs the
`addition` of the enrollment of the target, and the gate fails unless the key of the second card
opens the vault afterwards, as `cymenixos admit` adds a card to a machine that is installed.

The gate then boots the target alone with the same card, types the passphrase alone once the
target asks for it, and fails unless the initramfs asks the card for the hmac-secret, derives the
key and opens the vault, so the console of the target shows `cymenixos login:`. The CanoKey of
QEMU confirms the presence of the person by itself, as a card at a reader of NFC does.

A third boot unlocks the target from afar: its endpoint `dropbear` admits the key of
`foreign_code`, and once the target asks for the passphrase, the gate reads the challenge over SSH,
which must name the relying party and the salt, and sends `key:` with the key the installer
derived and reported on its console, as `cymenixos unlock` on a client with the card does. The
target must reach its login prompt with nobody at its console.
