# Capability wrapper

The function that builds the wrapper of a program that runs with capabilities: a copy of
`cymenixos` whose last line names the program in the store, `cymenixos wrapper target
<path>`. The generation writes the wrapper as a privileged program at the path of the program,
with mode `0755` and its capabilities; the wrapper raises them into the ambient set, restores the
variables of `/etc/environment` the loader dropped, and executes the program it names, so a program
whose `bin` entry is a script retains its capabilities and the variables of the session.
