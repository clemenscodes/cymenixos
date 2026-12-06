# Runit

The adapter `runit` of the port `flavors.(flavor).startup.init`. Its stages are plans: stage 1
follows every start step, stage 2 hands off to `runsvdir` over `/run/runit/service`, and stage 3,
the plan of its part `shutdown`, runs the shutdown steps of every contribution first, such as the
wake of the network interfaces, then turns off the swap, unmounts the file systems or remounts them
read only, remounts the root read only and syncs the disks. Every service is a directory whose `run` is a plan that hands off to the invocation of the
service, and whose `supervise` is a link into `/run/runit`, so the store stays read only. Its
programs `halt`, `poweroff` and `reboot` are plans that hand off to `runit-init` with `0` and `6`.
Its `program`, the first process of the flavor, is `runit`.

Every service has a `finish` beside its `run`, which `runsv` runs once the service ends, with its
exit status as the first argument, `-1` where a signal ended it. Where the service ended by itself
with a status other than zero, `finish` waits five seconds before `runsv` starts it again, so a
service that fails for good, such as one without its network or with a wrong secret, starts once
every six seconds at most instead of every second, and never floods the machine with processes.
A service that ends with zero restarts at once, and a service that a signal ended, as `sv down`,
`sv restart` and a switch end it, stops or restarts without delay. Five seconds keep the restart
of a service that failed early in the start, before a resource it needs was there, well within
the bound of 20 seconds of the gates, and the services of the accounts restart with the same delay.
The `finish` takes part in the digest of the supervision, as the plans do.

The supervision of a service is named for the service and for the digest of its plans, such as
`/run/runit/supervise.sshd.0c1f3a9e2b7d`, and a step of every activation creates its directory. A
service whose plans stay the same between two generations keeps its supervision and runs on
through a switch, and a service whose plans change gets a supervision of its own, so the `runsv`
of the old generation and the `runsv` of the new one never compete for one lock.

The services of a generation are one directory of the store with a link to every service, and
two steps that complete every activation publish it: `service_successor` links it at
`/run/runit/service.successor`, and `service_publication` renames that link over
`/run/runit/service`, in one step that nothing sees half done. Since these steps follow every
other step of the plan, the services of a new generation start only once its activation is done,
as "Transitions" in `docs/ARCHITECTURE.md` demands it, and `runsvdir` starts the new services,
stops those that are gone, and keeps those that stay.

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
not exist yet; the step repeats it every 100 milliseconds for up to 15 seconds until the service is
ready. A service whose
readiness is a `probe` gets a `check` beside its `run`, a plan that hands off to its probe, which
`sv check` runs; any other service is ready once it runs. A dependency on a port that contributes
no service, a readiness of `notification`, which runit cannot realize, and services that wait for
each other, such as a service that depends on the port of its own services, are errors of the
adapter, the last a `cycle` that names every such service.
