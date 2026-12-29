# Image signature

Runs `yubikey_image_signature` against simulated cards of two machines, tokens of SoftHSM behind
`simulated_token.c`, which plugs them in, counts every login and waits for the touch. `simulated_program.py`
answers for the agents and the windows. No case reaches a real card.

The cases are a card here and there, a card with another key, a missed touch, a wrong PIN, an awaited card, several files
with one PIN, the update of a key of Secure Boot, a card that an agent uses, a machine whose socket is gone and a closed window. After each, no process is left, and no file contains a PIN.
