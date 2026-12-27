# Probes

The part `probes` of the machine check: the invocations of the service `machine_probe`, built from
the probes a machine offers about itself. Every adapter offers its probes in the channel `probes`,
and every adapter of a home in the field `probes` of the channel `home`, as
`structures/channels` of the platform states them, so the check knows no adapter: it reads every
offered probe of the assembled machine and runs the probes that mark the `readiness` of the machine first and every other offered probe
after them, each in the order of its name. A probe of readiness is retried every 250
milliseconds for up to 90 seconds, since the start of a desktop follows the activation, and every
other probe with `repetition` for up to 15 seconds
and then reports `probe: ` with its expectation and the uptime of the machine in seconds, such as
`probe: hyprland running for clemens (6.3s)`, and each starts once the one before it reported.

After the offered probes come the probes of the check itself, which know the platform and the test values alone: the
oldest process of the account with a display has every session variable with a plain value that
the homes of the account state; every
path of a home that the roles of the flavor state, with every persisted directory below it, exists
and belongs to its account; every placed secret has its owner, its mode and its test value, and
every provided secret belongs to root with its mode; once and without a retry, no process of
systemd runs; once and without a retry, the parameter `init` of the kernel names the
activation below `/usr/lib`, so the start of the machine reads nothing below `/nix`; once and
without a retry, `/nix/store` refuses a write, as the start mounts it read only; and, once and
without a retry, no link below `/usr`, `/etc`, `/home`, `/root` and
`/var` points into the store and no file below `/usr`, `/etc`, `/home` and `/root` names a path of
the store, a hash of 32 letters and digits behind `/nix/store/`, so every file of the hierarchy
works verbatim on a system without a store. Last, once and without a retry, the check unmounts
`/nix/store` and `/nix` with every mount below them and proves that `/nix/store` is empty and
that no process maps a file of the store, so the machine, with every service and every session started and probed, runs on the hierarchy alone, as
on a system that never had a store, and every offered probe of a mount still finds `/nix`
mounted. Then, with the store unmounted, every program below `/usr/bin` and `/usr/sbin` proves
that a system without a store runs it as it is: an executable of ELF finds its loader and every
library with `ldd`, and a script finds the interpreter of its first line. `success_report` is the report a gate waits for, within the bound of its probes, once the start of
the machine ended with the report `cymenixos: activated` of its activation.

Every probe runs as a step of `emulation.probe_step`, so a probe that fails never stops the probes
after it: the step retries the probe within its bound, prints its output and
`error: probe: <expectation> failed` once the bound passed, notes the failure and lets the sequence
go on. The last invocation, `emulation.probe_summary`, reports `error: probe: <count> probes
failed` where any probe failed, and otherwise
`probe: every probe of the ledger /run/machine-probe-failures passed`, the success report, which no
other service of probes prints, so the gate waits for the last probe of the machine before its
power off and learns every failure of a start at once.
