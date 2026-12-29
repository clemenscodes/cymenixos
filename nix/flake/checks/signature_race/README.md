# Signature race

Runs the program `gpg-signature` against simulated agents of two machines and refuses a signature that
behaves otherwise than its cases state. No case reaches a real card.

`simulated_gnupg.py` answers as `gpg`, `gpgconf` and `gpg-connect-agent`. Which cards are plugged into a
machine, what is typed into its window and how its card is touched are files that a case replaces while
the program runs. `signature_race.py` contains the cases and runs them side by side: a key here, there and
at both machines, a card that is plugged in, pulled out or awaited, a machine that joins or leaves, a
missed touch, a wrong PIN, a card with another key, two cards with the same key in one machine, which
opens no window elsewhere, a window of another program and windows that the owner closes. After every case no process is left, and no file contains a PIN.
