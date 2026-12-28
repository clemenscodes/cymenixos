# FIDO2

The adapter `fido2` of the port `system.storage.unlocking.factors.(factor)`: a card of FIDO2, such
as a YubiKey or a Nitrokey, that answers the hmac-secret of a resident credential of its
`relying_party`, `cymenixos` by default, for the `salt`, 32 bytes in base64 that nobody needs to
retain secret. Its interface states the key `card` with both and the `modules` of the bus of the
card, `usbhid`, `hid_generic`, `xhci_pci` and `ehci_pci`, which an initramfs that asks a card
loads. The card alone yields no key: the unlocking `cryptsetup` realizes it in a conjunction with a
passphrase, whose key is the SHA-256 of the passphrase, a newline and the hmac-secret in base64, in
hexadecimal. A salt that is no 32 bytes in base64 is an error at its field. It offers its realization in
the channel `root` of the interface linux: the programs of `libfido2` for the command `cymenixos`
of every flavor, through which the command enrolls a card and reads its hmac-secret.

Its interface states the `assertion`, what an early start needs to ask a card for its secret, so
only this adapter knows FIDO2: the `challenge`, one line of the relying party, the salt and the salt
of the sealing, and the `text` of the shell that defines `card_secrets`, which waits up to a minute
for a card among the devices of hidraw, asks every card for the hmac-secret of every line of the
file of a challenge it receives as its first argument with both salts at once, 64 bytes, asking the
console for one touch for the subject of its second argument, and prints for every card the secret
of the salt and the secret of the salt of the sealing, each 32 bytes in base64, on a line of its
own. The first secret is the one a single salt yields, so a slot of an earlier enrollment still
opens. The salt of the sealing is a constant of the adapter, the SHA-256 of the text
`cymenixos sealing` in base64, which its key states with the recipients as its `sealing`, so the
unlocking derives the key of the sealing of the secrets of the machine from the same touch as the
key of the disk, as the owner decided on 2026-12-14: one touch and no PIN at a start. The text calls `fido2-assert`
by its name: the initramfs of the machine contains the program of `contents`, and an image that
starts without the store, such as an image of the bootloader that opens the disks before it starts the kernel, writes the program of
`programs`, linked statically by the part `early_programs`, at `/bin`. The `kernel` of such an image
builds in `HIDRAW`, through which the card answers.

Every machine states a `relying_party` of its own, such as `oro`: `cymenixos enroll` makes the
resident credential of a relying party with one and the same user, so a second enrollment of the
same relying party on a card replaces the credential of the first, and the machine that enrolled
first loses the hmac-secret its key derives from. Only the first machine of a card may retain the
default `cymenixos`.

Its setting `cards` names every card that opens the disks, each by its `fingerprint`, the first 16
hexadecimal digits in lowercase of the SHA-256 of the hmac-secret of that card for the relying
party and the salt, in base64 as the card reader returns it, as the owner decided on 2026-12-11.
The secret differs on every card and stays the same, and its digest reveals nothing of it. Its
interface states them as `card_fingerprints` of the key, so `cymenixos deploy` and `admit` name a
card that does not answer their collection and fail without `--partial-cards`, and print a card
that answers without a name with its fingerprint. Without named cards nothing is compared, and
every card that answers is printed with its fingerprint. A fingerprint of another form is an error
at its field. Its `recipient`, none by default, is the recipient of age of X25519 that the key of
the sealing of that card yields, which `cymenixos enroll` prints beside the fingerprint, and its key
states every named recipient in its `sealing`, so the secrets of the machine are sealed for every
card that opens its disks. A recipient of another form is an error at its field.
