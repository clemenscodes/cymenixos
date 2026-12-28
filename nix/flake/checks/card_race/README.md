# Card race

Runs the program `cymenixos` against simulated cards and refuses a race that behaves otherwise than
its cases state. No case reaches a real card.

`simulated_fido2.c` replaces the devices of libfido2, `simulated_token.c` wraps SoftHSM as the
tokens of PKCS#11, and `simulated_program.py` answers as `fido2-token`, `fido2-cred`, `ssh` and
`pinentry`. Every simulated card follows a script of steps, `<event>:<outcome>`: it answers with
that outcome once the event is in the journal, so the order of a race never depends on the time.
`card_race.py` contains the cases: the card that answers second, a card pulled out, a card plugged
in later, a refused PIN, a cancelled touch, a touch that ran out, a deadline that ends and the
request of another machine. One operation asks for one passphrase or PIN and one touch, and after
every case no process of the program is left.
