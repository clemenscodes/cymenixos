# PC/SC daemon

The adapter `pcscd` of the port `flavors.(flavor).security.tokens.smart_card`: the daemon `pcscd`
as a service of the service manager. It talks to the readers through the driver `ccid`, which the
YubiKey and most other smart cards need, and `gpg` and `ykman` share the key through it. The daemon is
built with polkit, runs as root and responds on the socket below `/run/pcscd`, a directory the
activation creates; it queries polkit for every account that reaches a reader or a card, and the
authorization, which receives the actions of pcsclite, admits exactly the accounts with a grant
of `smart_card.use`. Its package and the driver are programs of the generation.
