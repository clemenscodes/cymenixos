# plan_application

The use case of a plan: the `conductor` reads a plan from its source, orders its steps, resolves
every argument that names a parameter of the kernel, completes every step as a program and retries
it within its time bound, which the `clock` measures from the first attempt, states the error of a
step through its `error_report` and then replaces the process with the rescue when a step fails,
and with the handoff once every step has succeeded. Every error after the plan is read reaches the
rescue where the plan declares one: steps that cannot be ordered, a step or a handoff whose
parameter of the kernel is absent, and a handoff whose replacement of the process fails, so the
executor as process one offers its rescue instead of ending. It reaches the world through its
driven ports: `program_runner`, `process_replacement`, `error_report`, `kernel_parameter_reader`,
`pause`, `clock` and `plan_source`, which a `composition` names.
