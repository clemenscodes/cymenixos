# Authentication

The port `flavors.(flavor).session.desktop.authentication`: the agent that asks an account in the
graphical session to authenticate where the authorization of the flavor,
`flavors.(flavor).security.authorization`, allows an action only after an authentication, such as
mounting a disk, changing a connection of the system or running a program with the authority of
the machine. Without it, every such action is refused without a dialog.

The port names no dependency, and its interface offers its `agent`, the command the desktop starts
inside the session of the account. It names no dependency on the authorization either: every desktop already requires it through the grants it needs, so a
flavor with a desktop always has one, and an agent, whose start command the desktop receives,
would form a cycle with the desktop, which offers in the channel `authorization`.
