# Direnv

The adapter `direnv` of the port `flavors.(flavor).session.shell.project_variables`: direnv of its
`package`, that of the platform by default, hooked into every interactive zsh. When a directory
loads a shell of Nix that adds directories to `XDG_DATA_DIRS`, the hook adds their zsh completions
before the next prompt. Its file `.config/direnv/direnv.toml` states its settings, each the default
of direnv itself unless stated: its `environment_difference`, a boolean, `true` by default, which
`false` hides, and the `timeout` of its `warning`, a duration, none by default, after which
direnv warns that loading takes long. Its setting `nix_extension`, none by default, is the package
of an extension such as nix-direnv, which the home receives and
`.config/direnv/lib/nix-direnv.sh` loads. The data of direnv, `.local/share/direnv`, where it
retains the directories an account allowed, persists across a boot.

It offers its realization in the channels `shell` and `home` of the interface linux: the
initialization of zsh and its program with its files and variables for the home of its user.

Its texts in the formats of their tools are in `foreign_code` beside this file: `direnv.toml`,
`initialization.zsh` and `nix-direnv.sh`.
