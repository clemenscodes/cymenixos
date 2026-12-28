# PC/SC daemon

The adapter `pcscd` of the port `flavors.(flavor).security.tokens.smart_card`: the daemon `pcscd`
as a service of the service manager. It talks to the readers through the driver `ccid`, which the
YubiKey and most other smart cards need, and `gpg` and `ykman` share the key through it. The daemon is
built with polkit, runs as root and responds on the socket below `/run/pcscd`, a directory the
activation creates; it queries polkit for every account that reaches a reader or a card, and the
authorization, which receives the actions of pcsclite, admits exactly the accounts with a grant
of `smart_card.use`. Its package and the driver are programs of the generation. Its interface
states the `access` `shared_daemon`, since the daemon retains every reader and shares every card.

Its interface also states `card-server` as its `standalone_server`: a script that ends at once
where the socket `/run/pcscd/pcscd.comm` already exists, and otherwise creates `/run/pcscd` and
runs `pcscd` in the foreground with the drivers of `ccid` and without polkit, for a program that
reaches a card before the init runs the service of the daemon.

It realizes the use of a smart card, `smart_card.use`, for the authorization through the actions
of polkit that pcsclite governs, `org.debian.pcsc-lite.access_pcsc` and
`org.debian.pcsc-lite.access_card`, so the authorization knows no action of this tool. It offers
that realization in the channel `authorization`, its service in the channel `services`, and its
programs and its run directory in the channel `root` of the interface `linux`.

It writes no configuration of a program that reaches the card. A program with a driver of its
own, such as scdaemon of GnuPG, reads the `access` of this port through its own port and leaves
the reader to the daemon itself, as a key agent does with `disable-ccid` and `pcsc-shared` in the
`scdaemon.conf` of the home of its account. No program that runs as root starts an scdaemon that
reads `/etc/gnupg/scdaemon.conf`: the race of the cards of `cymenixos` reaches the card through
PKCS#11 and this daemon, its `card-pinentry` reaches only the agent of the account, and the
signature of the boot files writes these two options into the temporary home of its own GnuPG. So
the machine has no such file, and an agent that declines the smart card with `smart_card.presence =
"absence"` really reaches the card on its own.
