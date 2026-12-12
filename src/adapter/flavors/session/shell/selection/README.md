# Selection

The port `flavors.(flavor).session.shell.selection`, an `Option` of a list of adapters: every
program that selects a line among many, side by side, bound to the keys of the history and the
completion of every interactive shell, which its node selects by name in `adapter`, such as
`adapter = [ "fzf" "television" ];`. Its setting `default_selector`, none by default, names the
one among them that a role which needs a single tool of selection reads, such as an editor that
picks a file.

Every tool offers its `pickers` in its interface: `files`, the path of a program that lets the
person select a file below the working directory and prints its path, and `lines`, the path of a
program that lets the person select a line of the files below the working directory and prints
its path and its number, joined by a colon, such as `src/main.rs:12`. Each takes the text it
starts its search with as its first argument, where the caller has one. Its `default` is true for
the tool that `default_selector` names.

Every tool reads the theme of the appearance of its user, `flavors.(flavor).appearance.theme`,
where the flavor has one, and the setting `appearance` of the port is the exception of the
appearance of `core.appearance` for the tools of the selection alone, which every adapter lays over
the theme through `core.concern`.
