# Signature race

Runs the program `gpg-signature` against simulated agents of two machines and refuses a signature that
behaves otherwise than its cases state. No case reaches a real card.

`simulated_gnupg.py` answers as `gpg`, `gpgconf` and `gpg-connect-agent`. Which cards are plugged into a
machine, what is typed into its windows, which button is pressed and how its card is touched are files that a case replaces while
the program runs. `signature_race.py` contains the cases and runs them side by side: a key here, there and
at both machines, one card here while the absent one is awaited there, two cards in one machine, a reader
that does not answer yet, a card that is
plugged in nowhere and then here or there, a button pressed without the card, a card
that moves, a machine that joins or leaves, a link to an agent that is absent, lost or occupied, a missed touch, a wrong
PIN, a window whose time is over, a card with another key and windows that the owner closes. After every case no process
is left, and no file contains a PIN.
