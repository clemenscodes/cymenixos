# Snooze

The adapter `snooze` of the port `flavors.(flavor).services.task_scheduler`. Every task of its
settings and every task another adapter offers in the channel `tasks` is a service `task-<name>`
of the init, which `snooze` goes on waiting for the `time` of the task: every hour at its `minute`,
or every day at its `hour` and `minute`, then up to its `delay_bound` longer, in whole seconds and at random. At that
time it runs a program of invocations that first touches the stamp of the task below `/run/snooze` and then hands off
to the invocation of the task. A task that names a path on a pool that is absent in this start ends
before its invocation with an error that names both. Once the task has ended, the init starts the service again, so
it waits for the next time.

The stamp retains the times a task missed. `snooze` starts to look for the next time from the moment
the stamp was last touched, and its slack is a
whole hour or a whole day, so a time the machine missed while it was asleep runs once at once. The
directory of the stamps is memory and empty at every start of the machine, and every start touches
the stamp of every task, so a start never runs a time missed before it. The program `snooze`
appears below `/usr/bin`.

It reads the tasks the selected adapters offer in the channel `tasks` of the interface `linux`. It
offers the service of every task and the invocations of the phase `start` that touch the stamps
in the channel `services`, and its program and the directory of the stamps in the channel `root`.
