# Login

The port `flavors.(flavor).session.login`: the login on the terminals of a flavor. The names of
the terminals are names of a platform, so each adapter states them in its own setting `terminals`.
A change of its adapter needs a reboot, since a login that retains
the sessions of the machine takes over while the machine starts.

Its setting `actions`, none by default, states what happens when the lid closes,
`lid_switch.machine`, `suspension` by default, when it closes while the machine is at a dock,
`lid_switch.dock`, none by default, when one of its `keys` is pressed, the `power` key,
`power_off` by default, the `suspension` key, `suspension` by default, the `hibernation` key,
`hibernation` by default, and the `reboot` key, `reboot` by default, and what happens once every
session has been idle for its `idle.delay`, a duration of 30 minutes by default, its
`idle.action`, none by default. Each action is none, `null`, where nothing happens, or one of
`power_off`, `reboot`,
`halt`, `suspension`, `hibernation`, `hybrid_sleep`, `suspension_then_hibernation` and `lock`, and
every default is the one of elogind itself. A login that reacts to the lid, the keys and the idle
state realizes them, and with none stated it reacts as their defaults state; a login that cannot
react to them reports stated actions as an error at `actions`.

Its interface states the `actions` of a session, or none: `lock`, the program that locks the
session of its caller, `logout`, the program that ends every session of its caller, and
`suspension`, `hibernation`, `shutdown` and `restart`, the programs that suspend, hibernate, shut
down and restart the machine, each the path of a program in the store. Every other port locks,
logs out, suspends, hibernates, shuts down and restarts through these programs alone, as a
dependency on the login, and never through the tool of a login.

Its interface also states its `presence`, or none: a login that knows which session is active and
local at a seat names the `account_program`, the path of a program in the store that prints the
name of the account of that session and nothing where no session is active, so a service of the
machine, such as the remote desktop, reaches the user in front of the machine. The authorization
reads it to bind a grant to the presence of its principal, and a flavor whose login states none
admits no such grant.

What only a system knows of a login the port never states. On Linux, a login offers in the channel
`login` of the interface `linux` the `device_marker`, the mark a device rule sets on a device so
that the login hands it to the active session, which the authorization reads, and its
`runtime_directory_creation`, whether it creates the runtime directories of the accounts,
`/run/user/<uid>` at the first session of an
account: true, as elogind offers, or false by default, as agetty, which offers nothing
there. The account services read it, so exactly one of them creates the directory.

Its interface states whether it manages the `seats` of the flavor, opening the devices of the
graphics and of the input for the active session, a boolean: `true`, as elogind does, or `false`
by default, as agetty does. The port `flavors.(flavor).session.seat` reads it, so a flavor never has
two managers of its seats.
