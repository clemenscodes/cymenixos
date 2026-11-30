# Kitty

The adapter `kitty` of the port `flavors.(flavor).applications.terminal`: kitty, started as
`kitty` from `kitty.desktop`. Every user it serves receives the program in the profile of the
user and the file `.config/kitty/kitty.conf` in the home of the user, which states the family and
the size of the monospace font of the appearance of the user, the colors of the palette of the
theme of the user where the user has one, `foreign_code/colors.conf` filled with it, starts the login shell of the user, `.` by default,
listens for remote control on its socket, `unix:/tmp/kitty` by default, reloads no configuration by
itself, closes a window without a question and rings no bell. The shell of the user receives the
alias `kssh`, which runs `kitten ssh`, and every interactive zsh loads the integration of kitty
itself.

It reads the theme and the monospace font of the appearance, which its port depends on, each an
option and each that of the same flavor and the same user, and binds each with the exception of the setting `appearance`
of its node through `core.concern.binding`, so the terminal of alice may state a monospace size of
its own. Its settings are the `package` of kitty, the `remote_control`
with its `socket`, and the `shell` kitty starts. Its texts in the formats of their tools are in
`foreign_code` beside this file: `kitty.conf`, `colors.conf` and `initialization.zsh`.
