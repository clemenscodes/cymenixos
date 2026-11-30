# plan_adapter_plan_source_json_file

The adapter of the port `plan_source` that reads a plan from a file of JSON. A first line that
begins with `#!` names the interpreter of the file and is left out, so a plan is an executable of
its own. The `retry` of a step states its `interval` and its `time_bound`, each a duration of its
own in `milliseconds`, such as `{"interval": {"milliseconds": 250}, "time_bound": {"milliseconds":
15000}}`. An unknown field is an error.
