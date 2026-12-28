# Card

The port `flavors.(flavor).applications.keys.card`, an `Option` and a role of an account: the smart
card of the owner, such as a YubiKey, offered as a module of PKCS#11 to every program of the machine
and of every machine the account reaches over SSH, so a program that signs through PKCS#11, such as
the signature of the boot, signs with the card wherever it is plugged in. Its servers are a list of
adapters side by side, each on a socket of its own: its node selects them by their names in
`adapter`, such as `adapter = [ "p11_kit" ];`, and retains the settings of each under
`adapters.<name>`. The node of a flavor is the card of every user, and
`preferences.(user).applications.keys.card` states the card of one user.

Its setting `token` names the tokens the card offers, none by default, so an adapter offers every
token, and an account narrows it to the model of the card, such as the URI of PKCS#11
`pkcs11:model=YubiKey%20YK5`.

The port depends on the hardware tokens of the flavor, `flavors.(flavor).security.tokens.hardware_token`,
a map from the name of every token to its interface, so an adapter reaches the card through the
module of PKCS#11 a token offers in its interface and never names a token itself.

Its setting `forwardings` names the `origins`, the machines whose card reaches this one over a
remote shell, none by default. The interface of every adapter offers its `sockets`: the `local_path`
socket of its server and the `forwarding_directory` where the cards of the origins arrive, both
relative to the runtime directory of the account, which a remote shell reads to forward every card.
