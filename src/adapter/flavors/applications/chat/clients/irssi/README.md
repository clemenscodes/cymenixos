# Irssi

The adapter `irssi` of the port `flavors.(flavor).applications.chat.clients`: the `package` of its
settings, Irssi, the client of IRC in the terminal, by default, in the home of its user. Its file
`.irssi/config` is `foreign_code/config` with the `networks` of its settings, none by default, and
the `nick` of its settings, required, as the nick of every network. Every network names its
`servers`, each with its `address`, its `port`, 6697 unless it states another, and its
`autoconnection`, off unless it states it, which Irssi reaches over TLS with a verified certificate,
and its `channels`, which Irssi joins as it connects. Irssi never writes its settings back into the
file. It retains no directory across the starts of a machine whose root is erased. Its interface
names `irssi`, which offers Linux no desktop entry.

Where its user has a theme of the appearance, `flavors.(flavor).appearance.theme`, with the
exception of its own setting `appearance` laid over it, `.irssi/cymenixos.theme` is
`foreign_code/cymenixos.theme` with the colors of its palette as colors of 24 bits, and the
configuration names that theme and turns on the colors of 24 bits in `fe-common/core`. Where its
user has a region, `flavors.(flavor).region`, with the exception of its own setting `region` laid over it,
and its clock names a pattern of the time or a cycle of the hours, the configuration states it as
the format of the timestamps. An exception that is `null` declines its concern, so
Irssi retains its own colors and timestamps.

It supports the interface `linux` of the system and offers its realization in the channel `home` of
that interface.
