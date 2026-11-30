# Starship

The adapter `starship` of the port `flavors.(flavor).session.shell.prompt`: the prompt starship,
which every interactive zsh starts outside a terminal named `dumb`. Its file
`.config/starship.toml`, which `STARSHIP_CONFIG` names, states the prompt of cymenix in one line,
colored by the palette `appearance`, whose colors `accent`, `error`, `highlight`, `success` and
`warning` are the colors the prompt names. Where the person has a theme, with the exception of the
appearance of its node laid over it, `foreign_code/palette.toml` filled with its palette states
them; without one, `foreign_code/terminal_palette.toml` names colors of the terminal. Its interface offers the rendering `starship prompt`, the
program starship with the argument `prompt`, which prints the prompt for the working directory.

Its texts in the formats of their tools are in `foreign_code` beside this file:
`initialization.zsh`, `palette.toml`, `starship.toml` and `terminal_palette.toml`.
