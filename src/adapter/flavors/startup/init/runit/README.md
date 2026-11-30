# Runit

The adapter `runit` of the port `flavors.(flavor).startup.init`. Its stages are plans: stage 1
follows every start step, stage 2 hands off to `runsvdir` over `/run/runit/service`, and stage 3,
the plan of its part `shutdown`, turns off the swap, unmounts the file systems or remounts them
read only, remounts the root read only and syncs the disks. Every service is a directory whose `run` is a plan that hands off to the invocation of the
service, and whose `supervise` is a link into `/run/runit`, so the store stays read only. Its
programs `halt`, `poweroff` and `reboot` are plans that hand off to `runit-init` with `0` and `6`.
Its `program`, the first process of the flavor, is `runit`.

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
