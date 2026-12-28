# Lazygit

The adapter `lazygit` of the port
`flavors.(flavor).applications.development.version_control.clients`: lazygit among the
programs of the account. Its setting `shell` states what the shell of the account receives, nothing by
default: every name of `shell.aliases`, such as `g`, is an alias that runs lazygit, and every key of
`shell.bindings` types its command and runs it in every zsh of the account, so `shell.bindings."^g"
= "g";` starts lazygit with control and g. Its file
`.config/lazygit/config.yml`, the text of the account in `foreign_code/config.yml`, fetches nothing
by itself, stages a resolved conflict, wraps a commit message at 72 columns, shows the graph of
the log in topological order, treats `master` and `main` as the main branches, shows differences
through difftastic, and states the look of the panels and every key binding, and no color. Its settings name the `packages` of the `client` and of the
`comparison`, the program that renders the differences. Its interface offers lazygit of the
`client` as the `command` of its application, which another program starts, such as the manager of
files.

Where the account has a theme, `foreign_code/theme.yml`, filled with its palette, states the colors
of the panels, and the session of the account names that file first and the file of the adapter
after it in `LG_CONFIG_FILE`, so lazygit merges both.

The configuration takes its clock from the region of the account: the date as `gui.timeFormat` and
the time as `gui.shortTimeFormat`, each a layout of Go turned from the patterns of strftime of
`clock.patterns` of the region, such as `02.01.2006` for `%d.%m.%Y`, and where the region states no
pattern of the time, `15:04` for the hour cycle `twenty_four_hour_cycle` and `3:04PM` for
`twelve_hour_cycle`. What the region leaves out retains the clock of lazygit, `02 Jan 06` and
`3:04PM`. Where the monospace font of the account offers glyphs of icons, `features.icons`,
`gui.nerdFontsVersion` is `3`, so lazygit shows the icons of Nerd Fonts, and empty otherwise.

The theme it reads is the theme of the flavor, in which the exception of the appearance of its node
replaces every field it states, through `core.concern`, so an account states another theme for
lazygit alone at the node of the role or in `preferences`. The region and the monospace font are
bound the same way, through the exception `region` and the exception `appearance.fonts.monospace`
of the node, and `null` in either retains the clock or the glyphs of lazygit.

It supports the interface `linux` of the system and offers its realization in the channels `home`
and `shell` of that interface, the bindings of its keys as code of zsh in the channel `shell`. Its aliases reach the shell of the account through its interface, `aliases`.
