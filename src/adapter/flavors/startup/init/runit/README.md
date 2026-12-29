# Runit

The adapter `runit` of the port `flavors.(flavor).startup.init`. Its stages are programs of
invocations of the platform: stage 1 runs every invocation of the phase `start` of the services,
stage 2 hands off to `runsvdir` over `/run/runit/service`, and stage 3 runs the invocations of the
phase `shutdown` of every offer first, such as the wake of the network interfaces, then those of
its part `shutdown`, which turn off the swap, unmount the file systems or remount them read only,
remount the root read only and sync the disks. Every service is a directory whose `run` is a
program that hands off to the invocation of the service. Its programs `halt`, `poweroff` and
`reboot` hand off to `runit-init` with `0` and `6`. Its program `sv` controls the services of the
machine by their names, since it reads them below `/run/runit/service` unless `SVDIR` names another
directory: `sudo sv status mullvad_daemon` states one, `sudo sv down mullvad_daemon` stops it until
`sudo sv up mullvad_daemon` or the next start of the machine, and `sudo sv restart mullvad_daemon`
starts it again. A service that `pkill` ends starts again, since `runsv` supervises it.
Where another adapter brings the package of runit as well, this `sv` precedes the one of the package,
which names no directory of the machine.
Its `program`, the first process of the flavor, is `runit`. Its `kernel_restart_probe` is the
script `kernel-restart-probe`, which ends successfully where `/etc/runit/3` of the running machine
names `kexec_loaded`, which the last invocation of its part `shutdown` reads, so its stage 3
starts a kernel that kexec loaded, and with an error where that file lacks it, as on a system
before that invocation.

Where the init declares `services.restart.delay`, every service has a `finish` beside its `run`,
which `runsv` runs once the service ends, with its exit status as the first argument, `-1` where a
signal ended it, and that signal as the second. Where the service ended with a status other than
zero or by a signal other than TERM, as a crash or the kernel out of memory ends it, `finish` waits
that delay before `runsv` starts it again, so a service that fails for good, such as one without
its network or with a wrong secret, never floods the machine with processes. A service that ends
with zero restarts at once, a service that the signal TERM ended, as `sv restart` and a switch end
it, restarts without delay, and a service that `sv` stops, whose `supervise/stat` names the state it
wants, stops without delay, whatever ended it. A service that `sv force-restart` has to kill, since
it still ran after its thirty seconds, starts after the delay. Without that setting a service has no `finish`,
and `runsv` starts it again at its own pace, at most once a second.

The supervision of a service is named for the service, such as `/run/runit/supervise.sshd`, and an
invocation of every activation creates its directory.

The services of a generation are one directory of the store with a directory for every service,
and the last invocation of the phase `completion` of every activation publishes them with the
program `service-publication` below `/run/runit/service`, a directory of the runtime, never of the
store: every service there is a directory of its own whose `run`, `finish`, `check` and `log/run`
link into the store, whose `supervise` links to its supervision, and whose file `revision` retains
the digest of its programs without the line of their interpreter and of its `finish`. A new service
is prepared in a hidden directory and renamed to its path, so `runsvdir` starts it whole; a service
the generation no longer names is renamed to a hidden directory, which `runsvdir` neither starts nor
restarts, receives `sv exit` for its log and for itself, and goes only once its `runsv` has ended,
within ten seconds, so a service that returns at once, as at a roll-back, never meets the `runsv`
of its predecessor, which retains the lock of their shared supervision;
a service whose `revision` changed restarts with `sv -w 30 force-restart`, which kills it where it
still runs after thirty seconds, its log as well. A service that reports no run within those
thirty seconds, as a display manager or a daemon that starts slowly, is a warning that names it and
its status, never the end of the switch, since its supervisor goes on starting it and every other
service still receives its new revision. A service whose programs change only in their
interpreter, as a new shell changes every program, retains its directory and runs on, since a
program hands off to the service and never runs beside it, so a switch restarts exactly the
services it changes. Where `/run/runit/service` is still the link of an older generation into the
store, the program prepares the whole directory at `/run/runit/service.successor` and exchanges
the two in one rename. Since the invocation follows every other invocation of the activation, the
services of a new generation start only once its activation is done, as "Transitions" in `docs/ARCHITECTURE.md`
demands it.

The init of runit depends on the logging of its flavor where the flavor has one. A service that
states a log gets a directory `log` beside its `run`, as runit does it: its `run` hands off to the
recorder of the logging with the directory of the log of the service appended, the directory the
logging offers in the channel `logging` of the interface `linux` followed by the name of the log,
and `runsv` pipes the output of the service into it.
The `run` of the service hands off through `fdmove` of execline, which joins its standard error to
its standard output, so the log retains both. Runit offers the directory of every log as a
directory of the generation, which a switch never removes, and an invocation for the supervision
of every log. A service that states no log retains none, and a service that states a log in a flavor
without a logging, or with a logging that offers no directory, runs unlogged, so a flavor leaves its
logging empty without an error.

A service that depends on ports, by their values in `dependencies` and in `awaited_ports`, waits for
every service that
the node of such a port offers in the channel `services`: its `run` follows, before it hands off to
its invocation, an invocation for every such service that runs the program `readiness`: it fails
at once while `runsv` has not yet created the supervision of that service, its `supervise/ok`, and
otherwise runs `sv -w 1 check`, which waits up to one second itself, so no invocation ever asks a
supervision that does not exist yet. The invocation follows `services.readiness.retry` of the init:
where it is declared, it repeats the check at its interval until the service is ready or its time bound has passed,
every 100 milliseconds for ten seconds by default; a dependency still unready then ends the service
with an error, and `runsv` starts it again. Before those invocations, a service that names a path
of data checks that the pool of the path is present: without it the service prints an error that names
the path and the pool once, stays down until the next start, and never reaches its program.
A service whose
readiness is a `probe` gets a `check` beside its `run`, a program that hands off to its probe, which
`sv check` runs. A service whose readiness is a `bus_name` gets the same `check`, which hands off
to the probe of bus names that the init receives in `probes.bus_name`, with that name as its last
argument, so runit knows no program of the bus; any other service is ready once it runs. Two
providers that state different probes of bus names are an `offer_collision`, and a
readiness of a bus name in a flavor whose init receives no such probe is an error of the adapter.
A dependency on a port whose node offers
no service, unlike an awaited port, which may have none, a readiness of `notification`, which runit
cannot realize, and services that wait for
each other, such as a service that depends on the port of its own services, are errors of the
adapter, the last a `cycle` that names every such service.

It composes the root of its flavor with `root_composition.root` of the platform, from the values
the selected adapters offer in the channel `root` of the interface `linux`, the userland the channel `userland` offers for its
flavor, which it requires, the bootloader of the machine where it has one, and its own work: its
programs, its stages as `/etc/runit`, the directories of the logs, the invocations that prepare
every supervision and the invocation that publishes the services, which comes last in the phase
`completion`. Its `generation_entries` are the entries that composition yields.

It reads the services, the invocations of the start and of the shutdown and the probes that the
selected adapters offer in the channel `services` of the interface `linux`, and an offer fills the
port of its provider for every service that depends on that port.
