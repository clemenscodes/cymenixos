# Card

The port `flavors.(flavor).applications.keys.card`, an `Option` and a role of a person: the smart
card of a person, such as a YubiKey, offered as a module of PKCS#11 to every program of the machine
and of every machine the person reaches over SSH, so a program that signs through PKCS#11, such as
`sbsign` in the signature of the boot, signs with the card wherever it is plugged in. The node of a
flavor is the card of every user, and `preferences.(user).applications.keys.card` states the card of
one user.
