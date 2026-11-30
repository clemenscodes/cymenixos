# Zsh

The adapter `zsh` of the port `flavors.(flavor).base.shells.(shell)`: the files of zsh in `/etc`
that every account reads whose login shell is zsh, before the files of its own home, and zsh of
its `package` with the completions of Nix as programs of the hierarchy.

`/etc/zshenv` reads `/etc/profile` once for the first zsh of a session, puts the
`program_directories` of the port in front of the `PATH` it sets, and marks the session, so every
zsh started from it keeps the variables it inherits. It names the help of zsh and adds the
functions and completions below `/usr/share/zsh` to `fpath`. `/etc/zprofile` reads only its local
file. `/etc/zshrc` sets the options of the history, a history of 2000 entries in
`$HOME/.zsh_history`, the keys of `/etc/zinputrc`, the completion, the terminal of the GnuPG agent,
the colors of `ls`, the aliases `l`, `ll` and `ls`, the prompt `suse`, and a plain prompt for a
terminal of the type `dumb`. Each file reads its local file at its end, such as
`/etc/zshrc.local`, which root may create.

Its texts in the format of zsh are in `foreign_code` beside this file: `zshenv`, `zprofile`,
`zshrc` and `zinputrc`, which name the paths of the FHS.
