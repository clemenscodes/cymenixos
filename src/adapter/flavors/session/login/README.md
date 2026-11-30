# Login

The port `flavors.(flavor).session.login`: the login on the terminals of a flavor, such as `tty1`
and the serial console `ttyS0`. A change of its adapter needs a reboot, since a login that keeps
the sessions of the machine takes over while the machine starts.

Its interface states the `actions` of a session, or none: `lock`, the program that locks the
session of its caller, and `suspension`, `shutdown` and `restart`, the programs that suspend,
shut down and restart the machine, each the path of a program in the store. Every other port
locks, suspends, shuts down and restarts through these programs alone, as a dependency on the
login, and never through the tool of a login.

Its interface also states its `presence`, or none: a login that knows which session is active and
local at a seat names the `device_marker`, the mark a device rule sets on a device so that the
login hands it to that session. The authorization reads it to bind a grant to the presence of its
principal, and a flavor whose login states none admits no such grant.

Its interface states whether it creates the `runtime_directories` of the accounts, `/run/user/<uid>`
at the first session of an account: `creation`, as elogind does, or `omission` by default, as
agetty does. The account services read it, so exactly one of them creates the directory.
