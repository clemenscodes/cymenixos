# Card pinentry

The pinentry of a card that a person may plug into any machine: a program that speaks the protocol
of pinentry, Assuan, and answers `GETPIN` with the PIN that the first agent of GnuPG gives, which
it asks all at once with `GET_PASSPHRASE`: the agent of the person on this machine and every agent
forwarded below `/run/user/<id>/gnupg-remote/<machine>`, the person by `SUDO_UID` under sudo and by
the account that runs the program otherwise. Each agent shows its own pinentry on the screen of its
machine, so the request reaches the person at whatever machine the person works, and the requests
that did not answer end. `SETDESC` becomes the description and `SETPROMPT` the prompt of every request, and every other
command is accepted. A program that asks a pinentry for the PIN of a card, such as `rage` with the plugin of
the YubiKey through `PINENTRY_PROGRAM`, or the signature of the boot, uses it, so no PIN of a card
is ever read from a terminal.

Where `CARD_AGENT_SOCKET` names a socket, it asks that agent alone, so a request for the PIN of the
card of one machine, such as a worker of the decryption of `cymenixos` for a card forwarded from
that machine, appears only on the screen next to that card.
