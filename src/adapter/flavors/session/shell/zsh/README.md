# Zsh

The adapter `zsh` of the port `flavors.(flavor).session.shell`: zsh for an account, with its files
below `.config/zsh`, which `ZDOTDIR` names. `.zshenv` in the home reads the one below `.config/zsh`;
the variables of the session come from `/etc/zshenv`, which reads them through `/etc/profile`
before. Every default is the one of zsh itself, or nothing, so an account that states nothing receives
zsh as it ships.

`.zshrc` adds the zsh functions of every directory of `XDG_DATA_DIRS` and then, in this order:

- the suggestions from `zsh-autosuggestions`, where its setting `suggestions` states them, with
  their `strategies`, `history` by default as the plugin has it, `completion` and
  `previous_command_match`;
- the completion: where its setting `framework` states one, oh-my-zsh of its `package` with the
  `plugins` it names, none by default, whose cache `.cache/oh-my-zsh` it creates and which
  `.config/zsh/.zshenv` names; without one, the completion system of zsh itself, `compinit`;
- the `history` of the port: its `size`, the entries zsh retains and saves, the default of zsh
  where none is stated, and the `file` of its own setting `history`, a path below the home, such
  as `.local/share/zsh/zsh_history`, none by default, whose directory it creates;
- the colors of the highlighting of the syntax from the palette of the theme, where it states
  `highlighting` and the account has a theme, with the exception of the appearance of its node laid
  over it, `foreign_code/highlighting.zsh` filled with it, which colors every class of the
  highlighting as catppuccin does for zsh, commands green, strings and options yellow, separators
  and unclosed quotes red, and comments in the color of the border;
- the options of the history of the port, every one stated either way, so that no framework sets
  them instead of it: with the `scope` `account` every session of the account shares its history
  through `SHARE_HISTORY`, with `session` by default it stays in its session, and its
  `exclusions`, `consecutive_duplicate` and `space_prefix`, none by default, retain a line that
  repeats the line before or starts with a space out of the history;
- its `options`, every name an option of zsh it sets, none by default;
- the `key_map` of the `line_editor` of the port, `emacs` or `vi`, none by default, where zsh
  chooses for itself;
- the `opening` of its `initialization`, the `body` of every initialization the other adapters
  offer in the language `z_shell`, and the `body` of its own `initialization`;
- every alias of the roles its port reads and of its settings;
- the highlighting of the syntax from `zsh-syntax-highlighting`, where its setting `highlighting`
  states it, with its `highlighters`, `main` by default as the plugin has it;
- the search of the history by its prefix from `zsh-history-substring-search`, where the `search`
  of its setting `history` states it, on its `keys`, the `previous_match` on `^[[A` and the
  `next_match` on `^[[B` by default, the arrow keys up and down as the plugin documents them;
- the `conclusion` of every initialization in the language `z_shell`.

`.zprofile` is the `login` of its `initialization`, empty by default, which every login shell runs.

An alias two adapters offer with different values is an error at `aliases.<alias>` that names
both, unless its settings state that alias, which wins over every offered one. Its settings
state its `aliases`, none by default, further `variables` of the session, none by default, and its
`package`. It knows no program of another role and no path of one machine. Its interface offers its
package, and it runs the texts of the language `z_shell` alone: an offer whose
body or conclusion has texts in other languages but none in `z_shell` is an error at the path of its
provider, `initialization.body` or `initialization.conclusion` below it, which names the
languages it has texts in.

Its texts in the formats of their tools are in `foreign_code` beside this file: `completion.zsh`,
`framework.zsh`, `framework_variables.zsh`, `highlighting.zsh`, `highlighting_source.zsh`,
`history_file.zsh`, `history_search.zsh`, `home_zshenv`, `suggestions.zsh`, `zshenv` and `zshrc`.

It offers its program, its variables, its files and its directories as its realization in the
channel `home` of the interface linux.

It reads the aliases in the interfaces of the roles its port depends on, the terminals, the
editors, the managers and the remote storages of files, the clients of the version control, the
package managers and the multiplexers, and the initializations that the selected adapters offer
in the channel `shell` of the interface `linux`, which are code of zsh.
