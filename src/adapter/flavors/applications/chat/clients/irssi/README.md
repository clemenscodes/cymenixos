# Irssi

The adapter `irssi` of the port `flavors.(flavor).applications.chat.clients.(client)`: Irssi, the
client of IRC in the terminal, in the home of its user, as the old tree configured it. Its file
`.irssi/config` is `foreign_code/config` with the `nick` of its settings, required: it connects at
its start to the network Libera.Chat at `irc.libera.chat`, port 6697, over TLS with a verified
certificate, joins no channel, and never writes its settings back into the file. It keeps no
directory across the starts of a machine whose root is erased. Its interface names `irssi`, which
has no desktop entry.
