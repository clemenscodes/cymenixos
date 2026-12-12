# Authentication

The port `flavors.(flavor).session.desktop.authentication`: the agent that asks a person in the
graphical session to authenticate where the authorization of the flavor,
`flavors.(flavor).security.authorization`, allows an action only after an authentication, such as
mounting a disk, changing a connection of the system or running a program with the authority of
the machine. Without it, every such action is refused without a dialog.

It names no dependency on the authorization: every desktop already requires it through the grants
it needs, so a flavor with a desktop always has one.

Its interface offers the `passphrase_prompt`, the program of the session that requests the
passphrase of a key in a dialog of its desktop, a pinentry, which the agent of the keys of the
person reads as its prompt.
