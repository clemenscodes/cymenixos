# Age

The adapter `age` of the port `SecretDecryption` of `transition_application`: a file of age,
encrypted for the keys of age in the slots of PIV of the cards of the person, such as the copy of
the passphrase of the disks of a machine its declaration names, decrypted with the inserted card,
so the person types no secret but the PIN. It reads every slot of every inserted card from
`age-plugin-yubikey --list-all`, also one the plugin did not generate itself, asks
`age-plugin-yubikey --identity` with the serial and the slot of each for its identity, and lets
`age --decrypt` decrypt the file with those identities from its standard input, which asks for the
PIN at the terminal of the person and for a touch of the card. On standard error it names every
slot it offers, the PIV of the card with its serial and the slot of the plugin, with the name, the
policy of the PIN and the policy of touch the plugin lists, and the recipient, and before the
decryption it names that the PIV PIN is asked, not the FIDO2 PIN. The secret is the content of the
file, byte for byte.
