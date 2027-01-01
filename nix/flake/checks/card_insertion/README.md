# Card insertion

Runs `gpg-signature` with the real gpg, the real agent of GnuPG and `card-pinentry`, and refuses a signature without a
card that shows anything but the request of GnuPG to insert it. `simulated_reader.py` answers as the scdaemon of a card
that a file plugs in, and `simulated_pinentry.py` records every request of the agent. No case reaches a card or a display.

The cases are a button pressed without the card, which repeats the request, followed by the card, after which the window
for the PIN opens and the signature is verified, and a request in German that the owner closes, which ends the program without a
window for the PIN.
