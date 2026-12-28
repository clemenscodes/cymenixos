# lighting_presentation_command_line

The request `cymenixos lighting` of the command line `cymenixos`. It reads the configuration that `--configuration` names and runs
one command: `on`, `off`, `toggle`, `status`, or `brightness` with a percentage, such as `50`, or
a change, such as `+25` or `-25`. It shows the state of the lighting as JSON and every finding on
standard error, and it ends with an error where a device retained its old look.
