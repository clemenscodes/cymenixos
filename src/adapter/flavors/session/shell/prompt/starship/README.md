# Starship

The adapter `starship` of the port `flavors.(flavor).session.shell.prompt`: the prompt starship of
its `package`, that of the platform by default, which every interactive zsh starts outside a
terminal named `dumb`. Its file `.config/starship.toml`, which `STARSHIP_CONFIG` names, is its
setting `configuration`, a text in the format of starship, empty by default, so starship shows its
own prompt, between the palette `appearance`, which the file names first, and the table of that
palette, which it states last. A configuration therefore names neither `palette` nor the table
`palettes.appearance`. The palette offers the colors `accent`, `error`, `highlight`, `success` and
`warning`, which a configuration may name as styles. Where the account has a theme, with the
exception of the appearance of its node laid over it, `foreign_code/palette.toml` filled with its
palette states them; without one, `foreign_code/terminal_palette.toml` names colors of the
terminal. Its interface offers the rendering `starship prompt`, the program starship with the
argument `prompt`, which prints the prompt for the working directory.

It offers its realization in the channels `shell` and `home` of the interface linux: the
initialization of zsh and its program with its files and variables for the home of its user.

Its texts in the formats of their tools are in `foreign_code` beside this file:
`initialization.zsh`, `palette.toml`, `starship.toml` and `terminal_palette.toml`.
