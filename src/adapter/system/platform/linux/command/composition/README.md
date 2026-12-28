# Command composition

`linux.command_composition`: the one location that composes the command `cymenixos` of a machine
from the values its adapters offer in the channel `root`. `command_values` takes those values,
`root_values`, and yields the `programs` of every `command.programs` and the `variables` of every
`command.variables`, each once, and `command` hands them to `command_assembly`, which wraps the
program of the family `transition`. So an adapter of a card hands the command its module of
PKCS#11, an adapter of an elevation its program, and the platform names none of their tools. The
composition of the root of every flavor builds the command of its generation with it, and the platform builds `command` of a
machine with it from the values its default flavor offers in the channel `root`.
