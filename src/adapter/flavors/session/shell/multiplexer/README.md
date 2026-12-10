# Multiplexer

The port `flavors.(flavor).session.shell.multiplexer`, an `Option` of a list of adapters: every
program that keeps the sessions of the terminal of a person, with their panes, across the windows
that show them, side by side, which its node selects by name in `adapter`, such as
`adapter = [ "herdr" ];`, with the settings of each under `adapters.<name>`.

Every multiplexer receives the `labels` other roles show in a pane, such as an assistant of coding that shows its
account and its usage. A label has its `name`, the `agent` whose pane shows it and the `program`
that yields its text. The multiplexer offers the person a command of the name of every label: run
inside a pane of the multiplexer, it runs the program with its own arguments and its own input and
shows the text the program prints as the name of the agent of that pane, and outside a pane it
does nothing. So the role that contributes a label starts that command at its own events, by the name
it chose, and never knows the multiplexer.
