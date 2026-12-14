# Shell

The shells of Linux. `languages` names the language of every shell a session runs on Linux:
`posix_shell`, `bourne_again_shell`, `z_shell` and `friendly_interactive_shell`. The port
`flavors.(flavor).session.shell` states the language of its adapter among them, and a role that
initializes a shell states its text per language in an `initialization`: its `body`, which runs as
the shell starts, and its `conclusion`, which runs after every body, each a text of every language,
none by default.
