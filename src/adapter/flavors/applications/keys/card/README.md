# Card

The port `flavors.(flavor).applications.keys.card`, an `Option` and a role of a person: the smart
card of a person, such as a YubiKey, offered as a module of PKCS#11 to every program of the machine
and of every machine the person reaches over SSH, so a program that signs through PKCS#11, such as
`sbsign` in the signature of the boot, signs with the card wherever it is plugged in. The node of a
flavor is the card of every user, and `preferences.(user).applications.keys.card` states the card of
one user.

Its setting `token` is the URI of PKCS#11 of the tokens the card offers, by default `pkcs11:`,
which matches every token, and a person narrows it to the model of the card, such as
`pkcs11:model=YubiKey%20YK5`.

The port depends on the hardware tokens of the flavor, `flavors.(flavor).security.tokens.hardware_token`,
a map from the name of every token to its interface, so an adapter reaches the card through the
module of PKCS#11 a token offers, such as `libykcs11.so` of a YubiKey.

Its setting `forwardings` names the `origins`, the machines whose card reaches this one over a
remote shell, none by default. Its interface offers its `sockets`: the `local` socket of the
server of the card and the `forwarding_directory` where the cards of the origins arrive, both
relative to the runtime directory of the account, which a remote shell reads to forward the card.
