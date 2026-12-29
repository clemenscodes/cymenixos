# Forwarded signature

The program `gpg-signature`, which git calls as its gpg on a machine that reaches the agents of other
machines. Every call but a signature goes to gpg of the machine. `agent_names` names the machines
whose agents are forwarded to `/run/user/<id>/gnupg-remote/<name>`, so another flake calls it with
`callPackage` and its own names.

## Which machine asks

The rules are those of `card_windows` in the tokens of the flavor.

The cards of the signing key are the serials in the stubs of its signing subkeys in
`private-keys-v1.d`. For every machine that answers, the program asks its agent with
`SCD SERIALNO --demand=<serial>` which of these cards is plugged in, a question that a forwarded agent
permits. A card with another key counts as no card.

- A machine with a card of the key asks for the PIN of that card and names its serial. No other
  machine asks for it.
- A card that is plugged in nowhere is awaited at every machine without a card of the key: its window
  names the card and requests to insert it there. The PIN typed there waits in the memory of the program
  until that card is plugged into that machine, so one window is enough.
- A card that is plugged in or pulled out, and a machine that starts or stops answering, changes the
  windows within two seconds, and the signature goes on.

The first card that signs ends the program, which closes every other window. A window the owner closes
is not opened again for the same card, and once no window is left the program ends with an error.

## The PIN

The program asks for the PIN with `GET_PASSPHRASE` and hands it to gpg over a descriptor with the
pinentry mode `loopback`. A restricted agent, the extra socket, refuses that mode, so every machine
forwards its standard socket. It exists only in the memory of the program, never in an argument, the
environment, a file or a log, and belongs to one serial. scdaemon forgets a verified PIN when a touch
times out, so the program hands it over again and only the touch is repeated. A wrong PIN is asked again
at its machine. A forwarded agent does not tell how many tries remain.

Immediately before a signature the program demands the card by its serial. scdaemon then puts that card
first, so of two cards with the same key in one machine the named one signs and receives its PIN.

The program writes the text of every window it opens at another machine to
`/run/user/<id>/card-windows/<process>`. An older card pinentry at that machine hands the request on to
this one, whose own card pinentry refuses a window with such a text.
