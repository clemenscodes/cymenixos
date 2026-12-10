# Easy Anti-Cheat

The adapter `easy_anti_cheat` of the port `flavors.(flavor).applications.games.anti_cheat`: the
service of Easy Anti-Cheat Linux v2 of Epic Games, which a game such as Fortnite reaches from Wine
over the abstract socket `@easyanticheat_eos`, under the init of the flavor and with no part of
systemd.

- `program`, the program of Epic, unchanged, which the hierarchy links at
  `/usr/local/bin/easyanticheat_eos`, the path at which the launcher of Epic finds an installed
  service, so it never runs the installer of Epic, which requests systemd and `pkexec`.
- `activation`, the program that the service `easy_anti_cheat` of the init runs as root: it listens
  on `@easyanticheat_eos` and starts the program of Epic on demand with the socket.
- `notification`, the three functions the program of Epic calls from `libsystemd.so.0`, which only
  the service names in `LD_LIBRARY_PATH`.

A step of every activation, and so of every start, recreates
`/var/lib/easyanticheat_eos/authorizedusers` with one empty file named after the identifier of
every account of `players`, since the service of Epic refuses every connection of an account
without one. The service keeps no other state across starts.
