# Shell

The port `flavors.(flavor).session.shell`: the interactive shell a person works in once they have
logged in, exactly one. It receives the `aliases` of every other adapter and their
`initialization`: its `body`, the text every interactive shell runs in its start, and its
`conclusion`, the text the shell runs after every other part of its start, such as one that
replaces the shell, each under the name of the language it is written in. The port declares those
languages, `zsh` alone so far, so a text under another name is an error, and the shell runs the
text of its own language. Two contributions that state one alias with different values are an error
that names both contributors, and an alias of the settings of the shell wins over every
contribution. Its interface offers its `login_path`, a path of the Filesystem Hierarchy Standard
such as `/usr/bin/zsh`, which becomes the login shell of the account of its user in its flavor, and
its `package`, which the account database hands to the hierarchy as a program, so that path
exists and `/etc/passwd` names no path of the store.

Its setting `history` states the history every shell of a person keeps: its `size`, the entries
the shell keeps and saves, its `scope`, `session` by default, where every session keeps its own
history until it ends, or `account`, where every session of the account shares one history at
once, and its `exclusions`, the lines it keeps out of the history, `consecutive_duplicate`, a line
that repeats the line before, and `space_prefix`, a line that starts with a space, none by default.
Its setting `line_editor` states the `key_map` of the editor of the command line, `emacs` or `vi`,
none by default, where the shell chooses for itself. Every default is the one of the shell itself.

It reads the theme of the appearance of its user, `flavors.(flavor).appearance.theme`, where the
flavor has one, and its setting `appearance` is the exception of the appearance of
`core.appearance` for it alone, which its adapter lays over the theme through `core.concern`.

The tools of the shell are ports below it, each with its own adapter: the `prompt` every
interactive shell shows, the `navigation` into a directory by a part of its name, the `selection`
of a line among many, the `multiplexer` that keeps the sessions of a terminal, and the
`project_variables` it loads when it enters the directory of a project. Each of them reaches the
shell through its reception alone, so the shell knows none of them.

The files of a login shell in `/etc` are the port `flavors.(flavor).base.shells.(shell)` of the
machine, which this port does not touch.
