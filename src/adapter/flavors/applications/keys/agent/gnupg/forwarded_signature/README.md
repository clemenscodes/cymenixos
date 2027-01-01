# Forwarded signature

The program `gpg-signature`, which git calls as its gpg on a machine that reaches the agents of other
machines. Every call but a signature goes to gpg of the machine. `agent_names` names the machines
whose agents are forwarded to `/run/user/<id>/gnupg-remote/<name>`, so another flake calls it with
`callPackage` and its own names.

## Which machine asks

The cards of the signing key are the serials in the stubs of its signing subkeys in
`private-keys-v1.d`. For every machine that answers, the program asks its agent with
`SCD SERIALNO --demand=<serial>` which of these cards is plugged in, a question that a forwarded agent
permits. A card with another key counts as no card.

- On a machine with a card of the key, gpg signs with the agent of that machine. No other machine asks for
  that card.
- While a card of the key is plugged in nowhere, every machine that answers and has no card of the key
  requests its insertion, also beside the window for the PIN at another machine.
- While the agent of a machine answers but its card reader does not yet, no card counts as plugged in
  nowhere, since that reader may contain it.
- A card that is plugged in or pulled out, and a machine that starts or stops answering, changes this
  within two seconds, and the signature goes on.

The first signature ends the program, which closes every other window. A window the owner closes is not
opened again for the same request, and once no window is left the program ends with an error.

GnuPG finds the agent of another machine through a link in the directory of sockets that belongs to
`gnupg-remote/<name>`. The program creates the link where it is absent or leads to another socket.

## The windows

The program draws no window and reads no PIN. The agent of each machine opens both windows with the
pinentry of that machine. The request of the insertion is the sentence of GnuPG, "Please insert the card
with serial number", in the translation GnuPG has for the locale of the program, shown with
`GET_CONFIRMATION`. GnuPG itself would name the card in the stub of the key
at that machine, which may be plugged in elsewhere, so the program states the cards that are absent. Once
one of them is plugged in, this window closes and gpg starts, whose agent asks for the PIN.

After a wrong PIN, a missed touch or a window whose time is over, gpg starts again at the same machine,
and its agent asks for the PIN again when the card no longer remembers it. A restricted agent, the extra
socket, refuses `GET_CONFIRMATION`, so every machine forwards its standard socket.
