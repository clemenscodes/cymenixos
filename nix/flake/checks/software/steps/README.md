# The steps of the software

Each directory is one step of the check `software`, in the order the check lists them: a function
that yields the `name` of the step, its `machine`, a function of the flavor the walk adds to the
default flavor, its `success_report` and maybe its `prerequisite_reports`, `host_inputs`,
`console_inputs`, `error_reports` and `probe_bound_seconds`.
