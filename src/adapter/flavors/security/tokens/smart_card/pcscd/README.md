# PC/SC daemon

The adapter `pcscd` of the port `flavors.(flavor).security.tokens.smart_card`: the daemon `pcscd`
as a service of the service manager. It talks to the readers through the driver `ccid`, which the
YubiKey and most other smart cards need, and `gpg` and `ykman` share the key through it. The daemon is
built with polkit, runs as root and responds on the socket below `/run/pcscd`, a directory the
activation creates; it queries polkit for every account that reaches a reader or a card, and the
authorization, which receives the actions of pcsclite, admits exactly the accounts with a grant
of `smart_card.use`. Its package and the driver are programs of the generation.

It writes `/etc/gnupg/scdaemon.conf`, the system configuration that scdaemon of GnuPG 2.4 reads
before the one of its home, with `disable-ccid` and `pcsc-shared`, so every scdaemon of every home
and of every keyring of a program, also one that starts before the home of its account is placed,
reaches the card through pcscd in shared mode and never claims the reader through its own driver of
CCID or keeps the card for itself alone. So PKCS#11, such as the races of the cards of `cymenixos` and
the signature of the boot, reaches the card while gpg uses it. The manual of scdaemon calls
`pcsc-shared` somewhat dangerous, since scdaemon caches what it read from the card; for a YubiKey in
shared mode, scdaemon 2.4.9 checks before every use whether another program selected another
application on the card and selects its own again.
