# PC/SC daemon

The adapter `pcscd` of the port `flavors.(flavor).security.tokens.smart_card`: the daemon `pcscd`
as a service of the service manager. It talks to the readers through the driver `ccid`, which the
YubiKey and most other smart cards need, and `gpg` and `ykman` share the key through it. The daemon is
built with polkit, runs as root and responds on the socket below `/run/pcscd`, a directory the
activation creates; it queries polkit for every account that reaches a reader or a card, and the
authorization, which receives the actions of pcsclite, admits exactly the accounts with a grant
of `smart_card.use`. Its package and the driver are programs of the generation. Its interface
states the `access` `shared_daemon`, since the daemon keeps every reader and shares every card.

It realizes the use of a smart card, `smart_card.use`, for the authorization through the actions
of polkit that pcsclite governs, `org.debian.pcsc-lite.access_pcsc` and
`org.debian.pcsc-lite.access_card`, so the authorization knows no action of this tool.

It writes no configuration of a program that reaches the card. A program with a driver of its
own, such as scdaemon of GnuPG, reads the `access` of this port through its own port and leaves
the reader to the daemon itself, as a key agent does with `disable-ccid` and `pcsc-shared` in the
`scdaemon.conf` of the home of its account. No program that runs as root starts an scdaemon that
reads `/etc/gnupg/scdaemon.conf`: the race of the cards of `cymenixos` reaches the card through
PKCS#11 and this daemon, its `card-pinentry` reaches only the agent of the person, and the
signature of the boot files writes these two options into the temporary home of its own GnuPG. So
the machine has no such file, and an agent that declines the smart card with `smart_card.presence =
"absence"` really reaches the card on its own.
