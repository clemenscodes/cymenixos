# p11-kit

The adapter `p11_kit` of the port `flavors.(flavor).applications.keys.card`: the service
`card_server` of every login runs `p11-kit server` over `libykcs11` of yubico-piv-tool, limited to
the token of a YubiKey, on the socket `/run/user/<id>/p11-kit/pkcs11`, so a program reaches the
card plugged into this machine through `p11-kit-client.so` with `P11_KIT_SERVER_ADDRESS`. Every
machine forwards that socket over SSH onto the plain path
`/run/user/<id>/p11-kit-remote/<machine>/pkcs11` of every other machine, as it forwards its agent of
GnuPG. Its setting `forwarded_cards` names the machines that forward their card to this one, none by
default, and the service `card_forwarded_directories` of every login creates the directory of each,
since sshd binds a forwarded socket only into a directory that exists. The signature of the boot
signs through the card plugged into this machine first and otherwise through the first forwarded
card that answers, and the card asks for its touch where it is plugged in.
