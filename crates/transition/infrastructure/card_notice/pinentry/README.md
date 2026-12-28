# Pinentry

The adapter `pinentry` of the port `CardNotice` of the family `transition`: it tells the owner what
a card wants while it wants it, in the window of a pinentry, because a blinking card alone says
neither what it is for nor whether one card or every card must be touched. It starts the program
that `PINENTRY_PROGRAM` names, such as `card-pinentry` of the platform, sends the text as `SETDESC`
and asks `MESSAGE`, which `card-pinentry` shows at every machine at once, the own one and every one
whose agent is forwarded, as it asks for a PIN.

A new text replaces the window that shows the former one, so a collection of cards names what is
still missing after every touch. `close` sends the running pinentry `SIGTERM`, which `card-pinentry`
turns into the end of the window at every machine. Without `PINENTRY_PROGRAM` it shows nothing, and
a pinentry that does not start is named on the standard error and stops no operation of a card.
