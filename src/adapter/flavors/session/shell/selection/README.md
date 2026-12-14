# Selection

The port `flavors.(flavor).session.shell.selection`, an `Option` of a list of adapters: every
program that selects a line among many, side by side, bound to the keys of the history and the
completion of every interactive shell, which its node selects by name in `adapter`, such as
`adapter = [ "fzf" "television" ];`. Its setting `default_selector`, none by default, names the
one among them that a role which needs a single tool of selection reads, such as an editor that
picks a file.

Every tool offers its `pickers` in its interface: `files`, the path of a program that lets the
account select a file below the working directory and prints its path, and `lines`, the path of a
program that lets the account select a line of the files below the working directory and prints
its path and its number, joined by a colon, such as `src/main.rs:12`, or none where the tool has
no way to list the lines. Each takes the text it starts its search with as its first argument,
where the caller has one. Its `program` is the path
of the program of the tool itself, below the directory `bin` of its package, such as the `fzf` of
fzf, which a role that runs the tool in a way of its own puts on its path, such as a file manager
whose plugin of selection calls it. Its `default_selector` is true for the tool that the setting
`default_selector` names, and a reader picks the default tool by it through
`designated_interface` of the selection of the module system.

Every tool reads the theme of the appearance of its user, `flavors.(flavor).appearance.theme`,
where the flavor has one, and the setting `appearance` of the port is the exception of the
appearance of `core.appearance` for the tools of the selection alone, which every adapter lays over
the theme through `core.concern`.
