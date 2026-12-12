# Smart card

The port `flavors.(flavor).security.tokens.smart_card`, an `Option`: the access to the smart cards
and hardware keys that a reader offers.

Its interface states the `access` through which a program reaches a card: `shared_daemon`, a
daemon of PC/SC that keeps every reader and shares every card among the programs that reach it, so
a program with a driver of its own, such as scdaemon of GnuPG, leaves the reader to that daemon
and never claims the card for itself alone.
