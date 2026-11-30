# plan_application

The use case of a plan: the `conductor` reads a plan from its source, orders its steps, resolves
every argument that names a parameter of the kernel, completes every step as a program and retries
it within its bound, states the failure of a step through its `failure_report` and then replaces
the process with the rescue when a step fails, and with the handoff once every step has succeeded.
It reaches the world through its driven ports: `program_runner`, `process_replacement`,
`failure_report`, `kernel_parameter_reader`, `pause` and `plan_source`, which a `composition`
names.
