# Runit

The adapter `runit` of the port `flavors.(flavor).startup.init`. Its stages are plans: stage 1
follows every start step, stage 2 hands off to `runsvdir` over `/run/runit/service`, and stage 3,
the plan of its part `shutdown`, runs the shutdown steps of every contribution first, such as the
wake of the network interfaces, then turns off the swap, unmounts the file systems or remounts them
read only, remounts the root read only and syncs the disks. Every service is a directory whose `run` is a plan that hands off to the invocation of the
service. Its
programs `halt`, `poweroff` and `reboot` are plans that hand off to `runit-init` with `0` and `6`.
Its `program`, the first process of the flavor, is `runit`.

Where the init declares `services.restart.delay`, every service has a `finish` beside its `run`,
which `runsv` runs once the service ends, with its exit status as the first argument, `-1` where a
signal ended it. Where the service ended by itself with a status other than zero, `finish` waits
that delay before `runsv` starts it again, so a service that fails for good, such as one without
its network or with a wrong secret, never floods the machine with processes. A service that ends
with zero restarts at once, and a service that a signal ended, as `sv down`, `sv restart` and a
switch end it, stops or restarts without delay. Without that setting a service has no `finish`,
and `runsv` starts it again at its own pace, at most once a second.

The supervision of a service is named for the service, such as `/run/runit/supervise.sshd`, and a
step of every activation creates its directory.

The services of a generation are one directory of the store with a directory for every service,
and the step `service_publication`, which completes every activation, publishes them with the
program `service-publication` below `/run/runit/service`, a directory of the runtime, never of the
store: every service there is a directory of its own whose `run`, `finish`, `check` and `log/run`
link into the store, whose `supervise` links to its supervision, and whose file `revision` keeps
the digest of its plans without the line of their interpreter and of its `finish`. A new service
is prepared in a hidden directory and renamed into place, so `runsvdir` starts it whole; a service
the generation no longer names is renamed to a hidden directory, which `runsvdir` neither starts nor
restarts, receives `sv exit` for its log and for itself, and goes only once its `runsv` has ended,
within ten seconds, so a service that returns at once, as at a roll-back, never meets the `runsv`
of its predecessor, which keeps the lock of their shared supervision;
a service whose `revision` changed restarts with `sv -w 30 force-restart`, which kills it where it
still runs after thirty seconds, its log as well. A service that reports no run within those
thirty seconds, as a display manager or a daemon that starts slowly, is a warning that names it and
its status, never the end of the switch, since its supervisor keeps starting it and every other
service still receives its new revision. A service whose plans change only in their
interpreter, as a new program `cymenixos` changes every plan, keeps its directory and runs on,
since a plan hands off to the service and never runs beside it, so a switch restarts exactly the
services it changes. Where `/run/runit/service` is still the link of an older generation into the
store, the program prepares the whole directory at `/run/runit/service.successor` and exchanges
the two in one rename. Since the step follows every other step of the plan, the services of a new
generation start only once its activation is done, as "Transitions" in `docs/ARCHITECTURE.md`
demands it.

The init of runit depends on the logging of its flavor where the flavor has one. A service that
states a log gets a directory `log` beside its `run`, as runit does it: its `run` hands off to the
recorder of the logging with the directory of the log of the service appended, the directory of
the logging followed by the name of the log, and `runsv` pipes the output of the service into it.
The `run` of the service hands off through `fdmove` of execline, which joins its standard error to
its standard output, so the log keeps both. Runit contributes the directory of every log as a
directory of the generation, which a switch never removes, and a step for the supervision of
every log. A service that states no log keeps none, and a service that states a log in a flavor
without a logging is an error that names the dependency `logging`.

A service that depends on ports, by their values in `dependencies`, waits for every service that
the node of such a port contributes: its `run` follows, before it hands off to its invocation, a
step for every such service that runs the program `readiness`: it fails at once while `runsv` has
not yet created the supervision of that service, its `supervise/ok`, and otherwise runs
`sv -w 1 check`, which waits up to one second itself, so no step ever asks a supervision that does
not exist yet. The step follows `services.readiness.retry` of the init: where it is declared, the
step repeats the check at its interval until the service is ready or its time bound has passed,
and otherwise it checks once, so the service ends with an error and `runsv` starts it again.
A service whose
readiness is a `probe` gets a `check` beside its `run`, a plan that hands off to its probe, which
`sv check` runs; any other service is ready once it runs. A dependency on a port that contributes
no service, a readiness of `notification`, which runit cannot realize, and services that wait for
each other, such as a service that depends on the port of its own services, are errors of the
adapter, the last a `cycle` that names every such service.
