# Hardware token

The port `flavors.(flavor).security.tokens.hardware_token`, an `Option`: the kinds of hardware
token the accounts of the machine use, a list of adapters its node selects, side by side, such as
the YubiKeys beside the tokens of another maker, each with its tools, the access of the account at a
seat to it, and what the flavor does when one arrives or leaves.

It depends on the center of the notifications of every user,
`flavors.(flavor).session.desktop.notifications` by the name of the user, and on the panels of
every user, `flavors.(flavor).session.desktop.panel`, whose interface states the notifications a
panel serves itself, so an adapter shows an event of a token, such as a request to touch it, where
a user has notifications, whichever of the two serves them.

Its setting `notifications`, `presence` or `absence`, states whether an adapter shows those events
on the desktop. Left out, an adapter follows the notifications of the users: it shows them where
some user of the flavor has notifications, and nowhere else.

The interface of every adapter states its `pkcs11_module`, the path of the library of PKCS#11
through which a program reaches the keys of its tokens, or none where its tokens offer none, so a
program that loads such a module, such as p11-kit, knows no adapter.
