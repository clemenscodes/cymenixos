# transition_adapter_plan_runner_child_process

The adapter of the port `plan_runner` that starts a plan as a program, since a plan is an
executable, waits until it ends, and reports every status but success as an error.
