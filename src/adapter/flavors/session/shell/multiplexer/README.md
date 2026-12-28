# Multiplexer

The port `flavors.(flavor).session.shell.multiplexer`, an `Option` of a list of adapters: every
program that retains the sessions of the terminal of an account, with their panes, across the windows
that show them, side by side, which its node selects by name in `adapter`, such as
`adapter = [ "herdr" ];`, with the settings of each under `adapters.<name>`. Its setting
`automatic_attachment`, a boolean, states whether a graphical terminal attaches its multiplexer at
once, `true`, or leaves the start of the multiplexer to the account, `false`, the default.

It reads the theme of the appearance of its user, `flavors.(flavor).appearance.theme`, where the
flavor has one, and its setting `appearance` is the exception of the appearance of
`core.appearance` for the multiplexers alone, which every adapter lays over the theme through
`core.concern`, so a multiplexer retains its own colors where the exception states the theme
as `null`.

Every multiplexer reads the `labels` the assistants of the account offer in their interface,
`flavors.(flavor).applications.development.assistants`, as `assistants`, to show in a pane, such as an assistant of coding that shows its account and its usage. A label has its `name`,
the `agent` whose pane shows it and the `program` that yields its text. The multiplexer offers the account a command of the name of every label: run
inside a pane of the multiplexer, it runs the program with its own arguments and its own input and
shows the text the program prints as the name of the agent of that pane, and outside a pane it
does nothing. So the role that offers a label starts that command at its own events, by the name
it chose, and never knows the multiplexer.
