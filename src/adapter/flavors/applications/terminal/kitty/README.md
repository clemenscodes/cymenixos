# Kitty

The adapter `kitty` of the port `flavors.(flavor).applications.terminal`: kitty, started
as `kitty` from `kitty.desktop`, its windows of the class `kitty`. Every user it serves receives the program in the profile of the
user and the file `.config/kitty/kitty.conf` in the home of the user, which states the family and
the size of the monospace font of the appearance of the user, the family of its symbols font as
`symbol_map U+1F300-U+1FAFF`, so the pictographs come from that font, the colors of the palette of the theme
of the user where the user has one, `foreign_code/colors.conf` filled with it. The selection, the
cursor and an address show the highlight, the border of a window that rings its bell shows the
warning, and the bar of the tabs and the text of the tab with the focus show the shadow. The
borders, the tabs, the sixteen colors and the first three marks are the colors of the terminal of
the palette, each mark `foreign_code/mark.conf` with the background as its text. It starts the login
shell of the user, `.` by default. A stated `remote_control` lets kitty listen for remote control
on its `socket`, such as `unix:/tmp/kitty`, and on that socket alone; without it kitty allows no
remote control, as kitty does by default. The `bell.audio` of the node is `enable_audio_bell`, its
`confirmation.closing` `confirm_os_window_close`, `-1` or `0`, and its `scrollback.lines`
`scrollback_lines`; the `configuration.reloading` of the adapter, a boolean, is `auto_reload_config`, `0.1` for `true` and
`-1` for `false`, and its `background.opacity.adjustment`, a boolean, `dynamic_background_opacity`. A setting left out
writes no line, so kitty retains its own default. The shell of the user receives every alias of the
setting `aliases`, none by default, and every interactive zsh loads the integration of kitty itself.

It reads the theme, the monospace font and the symbols font of the appearance, which its port depends on, each an
option and each that of the same flavor and the same user, and binds each with the exception of the
setting `appearance` of its node through `core.concern`, so the terminal of alice may state a
monospace size of its own, and `appearance.fonts.symbols = null` retains the
pictographs of the monospace font. Its settings are the `package` of kitty, the `remote_control` with its
`socket`, the `shell` kitty starts, the `configuration.reloading`, the
`background.opacity.adjustment` and the `aliases`. Its texts in the formats of their tools are in
`foreign_code` beside this file: `kitty.conf`, `colors.conf`, `mark.conf` and
`initialization.zsh`.

It supports the interface `linux` of the system and offers its realization in the channels `applications`,
`desktop`, `home` and `shell` of that interface: its desktop entry, `kitty.desktop`, and the class
of its window, `kitty`, in the channel `applications`, and the same in `terminals` of the channel
`desktop`, by which a desktop swallows the windows of its terminal, each beside its command, and its
integration as code of zsh in the channel `shell`. Its aliases reach the shell of the account through its interface, `aliases`.
