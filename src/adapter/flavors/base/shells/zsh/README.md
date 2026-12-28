# Zsh

The adapter `zsh` of the port `flavors.(flavor).base.shells.(shell)`: the files of zsh in `/etc`
that every account reads whose login shell is zsh, before the files of its own home, and zsh of
its `package` as a program of the root. It names no other tool: the completions of a tool, such
as those of Nix, come from the adapter of that tool, which writes them below `/usr/share/zsh`.

`/etc/zshenv` reads `/etc/profile` once for the first zsh of a session, puts the
`program_directories` of the port in front of the `PATH` it sets, and marks the session, so every
zsh started from it retains the variables it inherits. It names the help of zsh and adds the
functions and completions below `/usr/share/zsh` to `fpath`. `/etc/zprofile` reads only its local
file. `/etc/zshrc` sets the options of the history, the history of the setting `history`, the
keys of `/etc/zinputrc`, the completion, every terminal variable offered in the channel `shells`
of the interface `linux`, exported once as the terminal of the session, the colors of `ls`, the
aliases `l`, `ll` and `ls`, the prompt, and a plain prompt for a terminal of the type `dumb`.
The prompt is the `rendering` of the prompt of the flavor, which zsh runs for every prompt, or the
prompt `suse` where the flavor states no prompt or the shell declines it. Each file reads its local file at its end, such as `/etc/zshrc.local`, which root may
create.

The setting `history` states the `size` of the history, which `/etc/zshrc` sets as `SAVEHIST` and
`HISTSIZE`, and its `file`, which it sets as `HISTFILE`. Each is nothing by default, so zsh retains
its own history of 30 entries in memory and saves none. A `file` without a `size` saves nothing
either, since zsh saves no entry while `SAVEHIST` is unset.

Its texts in the format of zsh are in `foreign_code` beside this file: `zshenv`, `zprofile`,
`zshrc` and `zinputrc`, which name the paths of the FHS.

It offers the files and the program in the channel `root` of the interface `linux`.
