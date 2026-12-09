# Environment

A step of the check `software`: the generation of a machine of the platform Linux whose flavor `console` states kitty as the terminal
of every user, the package store `nix`, dbus as its message bus, runit as its account
services, linux_pam as its stack and polkit as its authorization, which grants alice
`package_store.use`, with alice as its user, whose entry of preferences on the machine names the
socket `unix:/tmp/alice-machine` for kitty. The share of the store takes its writes in memory, so
the daemon of Nix runs over the store of the build.

alice owns a configuration of her account beside it, which replaces her entry of preferences: it
names the socket `unix:/tmp/alice-account`, adds ripgrep, whose role writes a file of her home and
states `RIPGREP_CONFIG_PATH`, and adds the agent of her keys gnupg, a service of her sessions.
`platform.account` builds the generation of her home from it against the roles of the machine; the
program service of the step is no role of the machine and changes no home. The step registers that
generation and its closure in the database of the store, as a substituter would provide it, and
the program service then logs alice in with `runuser --login`, a login session whose runtime
directory `pam_rundir` creates, since the flavor has no login that creates the runtime directories,
without privilege, five times in a row: a session checks that her home is the home of the
machine, with the socket of the machine, without `RIPGREP_CONFIG_PATH` and without the agent; she
runs `cymenixos home switch` with that generation, which the daemon realises and roots in her
state directory; a new session checks that kitty listens on her own socket, that the session names
`RIPGREP_CONFIG_PATH`, that her ripgreprc is hers and that gpg-agent runs as her within 10 seconds, the time her
supervision needs to start it on a host under the load of every gate; she runs
`cymenixos home roll-back`; once no process of alice runs any more, so `pam_rundir` has removed the
runtime directory and the supervision of her services has ended them and builds the next one anew instead of letting the login join it, a new session checks that the home of the machine is back, the
ripgreprc is gone and the agent neither is a service of her session nor runs. The step fails
unless the serial console states every report within 20 seconds from the start of its boot.
