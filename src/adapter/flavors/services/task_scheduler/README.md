# Task scheduler

The port `flavors.(flavor).services.task_scheduler`: the tasks a flavor runs at fixed times. Every
task of `tasks` is a name, an invocation and its `time`: its `hour` of the day, or every hour
where it states none, its `minute`, and the `delay_bound`, a `duration` in whole seconds, 0 by
default, up to which it waits for a random time after that. A time the machine missed while it was off or asleep runs once as soon as it
can, and a new start of the machine runs nothing that was missed before it.

The port receives `tasks` of the same form from the adapters of other ports, such as the times at
which the lighting goes dark and lights up again, and runs them beside the tasks of its settings.
