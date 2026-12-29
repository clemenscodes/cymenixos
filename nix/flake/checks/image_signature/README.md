# Image signature

Runs `yubikey_image_signature` against simulated cards of two machines, tokens of SoftHSM behind
`simulated_token.c`, which plugs them in, counts every login and waits for the touch. `simulated_program.py`
answers for the agents and the windows. No case reaches a real card.

SoftHSM destroys its sessions before OpenSSL closes them at the end of a program, which ends it with SIGSEGV after the
signature is written. So the simulated token closes no session from that moment on. The module of the real card,
`libykcs11`, is written in C and destroys nothing at the end of a program.

The cases are a card here and there, a card with another key, a missed touch, a wrong PIN, an awaited card, several files
with one PIN, the update of a key of Secure Boot, a card that an agent uses, an agent that takes the card
after the PIN, before the login or before the signature, two cards of the key in one
machine, a machine whose socket is gone and a closed window. After each, no process is left, and no file contains a PIN.
