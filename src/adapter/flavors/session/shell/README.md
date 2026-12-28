# Shell

The port `flavors.(flavor).session.shell`: the interactive shell an account works in once they have
logged in, exactly one. It depends on the roles that give an account aliases, the terminals, the
editors, the managers and the remote storages of files, the clients of the version control, the
package managers and the multiplexers, each a map, and its adapter reads the `aliases` of their
interfaces. An adapter for Linux offers in the channel `shell` of the interface `linux` its
`initialization`, code of a shell: its `body`, the text every interactive shell runs in its start, and its
`conclusion`, the text the shell runs after every other part of its start, such as one that
replaces the shell, each under the name of the language it is written in. The shell structures of
the platform Linux, `cymenixos.linux.structures.shell`, declare those languages as an enumeration
of the languages of shells, never of the adapters of the port:
`posix_shell`, the command language of POSIX that every shell of the family of the Bourne shell
reads, `bourne_again_shell`, the language of bash, `z_shell`, the language of zsh, and
`friendly_interactive_shell`, the language of fish, each with every extension of its own, so a key
of an initialization names a language by its full name and never a program. A text under another
name, such as `zsh`, is an error. A language is a vocabulary of its own, apart from the adapter
that runs it: the language `z_shell` stays the name of the text a provider writes for zsh,
whatever adapter of this port runs it, and a second adapter of zsh reads the same texts. A provider states
a text in every language it has one for, since it never knows the shell its user chooses: a
dependency of a provider on the shell would close a cycle, as the shell reads what the
provider offers.

The adapter of the port runs the texts of the language of its shell alone, which only the adapter
knows. An offer that states an initialization, its body or its conclusion, without
a text in that language is an error at the path of its provider, which names the language the
shell runs and the languages the provider has texts in, so a text is never dropped in silence;
two roles that state one alias with different values are an error that names both, and an alias of the settings of the
shell wins over every offer. Its interface offers its `package`, whose main program becomes the
login shell of the account of its user in its flavor: an adapter of the users writes it where its
system retains programs, such as `/usr/bin/zsh` on Linux, so no path of the store is the login shell.

Its setting `history` states the history every shell of an account retains: its `size`, the entries
the shell retains and saves, its `scope`, `session` by default, where every session retains its own
history until it ends, or `account`, where every session of the account shares one history at
once, and its `exclusions`, the lines it leaves out of the history, `consecutive_duplicate`, a line
that repeats the line before, and `space_prefix`, a line that starts with a space, none by default.
Its setting `line_editor` states the `key_map` of the editor of the command line, `emacs` or `vi`,
none by default, where the shell chooses for itself. Every default is the one of the shell itself.

It reads the theme of the appearance of its user, `flavors.(flavor).appearance.theme`, where the
flavor has one, and its setting `appearance` is the exception of the appearance of
`core.appearance` for it alone, which its adapter lays over the theme through `core.concern`.

The tools of the shell are ports below it, each with its own adapter: the `prompt` every
interactive shell shows, the `navigation` into a directory by a part of its name, the `selection`
of a line among many, the `multiplexer` that retains the sessions of a terminal, and the
`project_variables` it loads when it enters the directory of a project. Each of them reaches the
shell through its aliases or its code of a shell alone, so the shell knows none of them.

The files of a login shell in `/etc` are the port `flavors.(flavor).base.shells.(shell)` of the
machine, which this port does not touch.
