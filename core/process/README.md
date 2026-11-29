# Process

What a machine starts: an `invocation` of a program with its `arguments`, each a text or a
parameter of the kernel, and its `environment`; a `step`, an invocation with the steps it follows
and its `retry`; and a `plan` of steps with the `handoff` that replaces the process once every
step has succeeded and the `rescue` that replaces it when a step fails. The executor of plans
follows a plan, and every adapter that works early, starts the system or activates a generation
contributes its steps.
