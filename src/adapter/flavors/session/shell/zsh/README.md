# Zsh

The adapter `zsh` of the port `flavors.(flavor).session.shell`: zsh for a person, with its files
below `.config/zsh`, which `ZDOTDIR` names. `.zshenv` in the home reads the one below `.config/zsh`,
which names oh-my-zsh and its cache; the variables of the session come from `/etc/zshenv`, which
reads them through `/etc/profile` before. `.zprofile` sets the colors of `less` for every login
shell. `.zshrc` adds the zsh functions of every directory of `XDG_DATA_DIRS`, loads the suggestions
from the history, the `plugins` of oh-my-zsh it names (`git`, `git-flow`, `colored-man-pages` and
`colorize`), keeps a history of `history.size` entries, 10000 by default, in
`.local/share/zsh/zsh_history`, colors the highlighting of the syntax from the palette of the theme,
`foreign_code/highlighting.zsh` filled with it, which colors every class of the highlighting as
catppuccin does for zsh, commands green, strings and options yellow, separators and unclosed quotes
red, and comments in the color of the border, where the person has a theme, with the exception of
the appearance of its node laid over it, binds the keys of vi, then runs the `body` of every
initialization the other adapters contribute in the language `zsh`, its own `initialization`, and
every alias of the other adapters and of its settings, and loads the highlighting of the syntax and
the search of the history by its prefix, and then the `conclusion` of every initialization in the
language `zsh`.

An alias two adapters contribute with different values is an error at `aliases.<alias>` that names
both, unless its settings state that alias, which wins over every contributed one. Its settings state its `aliases`,
by default `hex`, `dec`, `sudo` and `ls` through eza, further `variables` of the session, none by
default, and the text of its own `initialization`. It knows no program of another role and no path
of one machine. Its interface offers its program.

Its texts in the formats of their tools are in `foreign_code` beside this file: `highlighting.zsh`,
`home_zshenv`, `zprofile`, `zshenv` and `zshrc`.
