# systemd

The gate `systemd`: it reads the closure of the generation of `machine`, the one machine of every
module, and refuses every store path whose name contains `systemd` and every package that brings
units of systemd, a file `*.service` below its `lib/systemd` or `etc/systemd`, since CymenixOS
ships no part of systemd, as `docs/ROADMAP.md` states.
