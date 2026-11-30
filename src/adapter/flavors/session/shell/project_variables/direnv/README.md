# Direnv

The adapter `direnv` of the port `flavors.(flavor).session.shell.project_variables`: direnv with
nix-direnv, hooked into every interactive zsh. When a directory loads a shell of Nix that adds
directories to `XDG_DATA_DIRS`, the hook adds their zsh completions before the next prompt. Its
file `.config/direnv/direnv.toml` hides the difference of the environment and waits 100 hours
before it warns, and `.config/direnv/lib/nix-direnv.sh` loads nix-direnv. The data of direnv,
`.local/share/direnv`, where it keeps the directories a person allowed, persists across a boot.

Its texts in the formats of their tools are in `foreign_code` beside this file: `direnv.toml`,
`initialization.zsh` and `nix-direnv.sh`.
