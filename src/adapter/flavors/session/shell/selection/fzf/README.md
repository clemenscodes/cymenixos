# Fzf

The adapter `fzf` of the port `flavors.(flavor).session.shell.selection`: fzf of its `package`,
that of the platform by default. Its setting `integrations`, none by default, names the scripts of
fzf every interactive zsh whose line editor runs sources: `key_bindings`, its key bindings, and
`completion`, its completion, each through `foreign_code/source.zsh` inside
`foreign_code/initialization.zsh`. `FZF_DEFAULT_OPTS` states its default options, where there are
any: where the person has a theme, with the exception of the appearance of its node laid over it
through `core.concern`, the colors of fzf from its palette, `foreign_code/colors.txt` filled with
it, the background and the foreground, the selection for the selected line, the accent for every
mark and the highlight for the spinner, followed by its setting `options`, none by default.

Its interface offers its `pickers`: `files`, the program `fzf-files`, fzf over the files below
the working directory, `file_picker.sh`, and `lines`, the program `fzf-lines`, fzf over every line
ripgrep finds below it, which prints the path and the number of the line the person selects,
`line_picker.sh`. Each passes its first argument to fzf as the text its search starts with. Its
`default` is true where the setting `default_selector` of its node names it.

Its texts in the formats of their tools are in `foreign_code` beside this file: `colors.txt`,
`initialization.zsh` and `source.zsh`.
