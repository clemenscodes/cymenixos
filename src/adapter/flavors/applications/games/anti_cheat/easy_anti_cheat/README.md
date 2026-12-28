# Easy Anti-Cheat

The adapter `easy_anti_cheat` of the port `flavors.(flavor).applications.games.anti_cheat`: the
service of Easy Anti-Cheat Linux v2 of Epic Games, which a game such as Fortnite reaches from Wine
over the abstract socket `@easyanticheat_eos`, under the init of the flavor and with no part of
systemd.

- `program`, the program of Epic, unchanged, which the root of the flavor links at
  `/usr/local/bin/easyanticheat_eos`, the path at which the launcher of Epic finds an installed
  service, so it never runs the installer of Epic, which requests systemd and `pkexec`.
- `activation`, the program `socket-activation` that the service `easy_anti_cheat` of the init
  runs as root: it listens on `@easyanticheat_eos` and starts the program of Epic on demand with
  the socket and `EAC_MODE_SERVICE=1`.
- `notification`, the library `libsystemd.so.0` with the three functions the program of Epic calls,
  which only the service names in `LD_LIBRARY_PATH`.
- `source`, the commit of the repository `runit-socket-activation` both are built from, in Rust,
  as the owner decided on 2026-12-10.

The settings `activation` and `notification` of the adapter are these two derivations by default,
and a configuration states another derivation for either, such as a build of a local checkout of
`runit-socket-activation`; the service runs `bin/socket-activation` of `activation` and finds
`lib/libsystemd.so.0` of `notification`.

An invocation of the phase `transition`, so of every start and every switch, recreates
`/var/lib/easyanticheat_eos/authorizedusers` with one empty file named after the identifier of every
account of `players`, since the service of Epic refuses every connection of an account without one.
The service retains no other state across starts. A player that `accounts` of the interface of
`system.users` does not name is an error of the evaluation at `players.<player>`, so no activation
fails on an account that does not exist.

Its setting `start_flavor`, none by default, names the flavor whose start EAC accepts, such as
`eac`. Where it is stated, it offers the root the program `easy-anti-cheat-restart` and its
desktop entry `Restart into <flavor>`, which opens in a terminal, chooses that flavor for the next
start through `cymenixos next`, which requests the password of `sudo` there where it needs one, and
restarts the machine through the action `restart` of the login of the flavor. A flavor whose login
offers no such action refuses the setting with an error at `start_flavor`.

It supports the interface `linux` of the system and offers its realization in the channels `root`
and `services` of that interface.
