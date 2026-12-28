# Smart card

The port `flavors.(flavor).security.tokens.smart_card`, an `Option`: the access to the smart cards
and hardware keys that a reader offers.

Its interface states the `access` through which a program reaches a card: `shared_daemon`, a
daemon of PC/SC that retains every reader and shares every card among the programs that reach it, so
a program with a driver of its own, such as scdaemon of GnuPG, leaves the reader to that daemon
and never claims the card for itself alone.

Its interface also states the `standalone_server` of an adapter, the path of a program that serves
the cards in the foreground until it ends, without the init and without an authorization, for a
program that reaches a card before the init runs its services, such as the unsealing of the
secrets at a start, or none where the adapter offers none. Where the shared daemon already serves
the cards, that program ends at once and leaves them to it.
