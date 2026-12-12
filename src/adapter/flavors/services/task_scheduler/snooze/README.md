# Snooze

The adapter `snooze` of the port `flavors.(flavor).services.task_scheduler`. Every task of its
settings and every task it receives from another port is a service `task-<name>` of the init, which
`snooze` keeps waiting for the `time` of the task: every hour at its `minute`, or every day at its
`hour` and `minute`, then up to its `delay_bound` longer, in whole seconds and at random. At that
time it runs a plan that first touches the stamp of the task below `/run/snooze` and then hands off
to the invocation of the task, and once the task has ended, the init starts the service again, so
it waits for the next time.

The stamp keeps the times a task missed. `snooze` starts to look for the next time from the moment
the stamp was last touched, and its slack is a
whole hour or a whole day, so a time the machine missed while it was asleep runs once at once. The
directory of the stamps is memory and empty at every start of the machine, and every start touches
the stamp of every task, so a start never runs a time missed before it. The program `snooze`
appears below `/usr/bin`.
