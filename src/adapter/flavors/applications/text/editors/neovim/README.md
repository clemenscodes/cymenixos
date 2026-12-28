# Neovim

The adapter `neovim` of the port `flavors.(flavor).applications.text.editors`: neovim, from the
package of its settings, `neovim` of nixpkgs by default, a program of the account, started as `nvim`
from `nvim.desktop`. Where its setting `configuration_directory` names a directory, `.config/nvim`
of the home is a link to it, so a checkout of the configuration stays writable and a change takes
effect at the next start, with no new generation. Where its setting `configuration_source` names a
tree of the store as well, the invocation `linux.checkout` of the platform, in the activation of the home, copies that tree to the
directory as a writable tree of the account once the home is written, only while nothing exists there,
so a freshly installed machine has the configuration of neovim, and a checkout the account retains
stays as it is. Its setting `shell` states what the shell of the account receives, nothing by
default: every name of `shell.aliases`, such as `vim` and `vi`, is an alias that runs the `nvim` of
its package, and every key of `shell.bindings` types its command and runs it in every zsh of the
account, so `shell.bindings."^n" = "nvim .";` opens the working directory with control and n. As
the default editor of its node, it states its command `nvim` in `EDITOR` in every session of its
user, and it opens executables, objects and every file of an unknown type. Its state, its data and its cache, `.local/state/nvim`, `.local/share/nvim` and
`.cache/nvim`, persist on a machine whose home is erased at every start.

It shows a text inside a terminal. It compares two files as the tool `nvimdiff` of git did, read
only with the revision beside the original: `nvim -R -f -d -c "wincmd l"`. It merges three in the
layout of the former configuration of git, `(LOCAL,BASE,REMOTE) / MERGED + (LOCAL,MERGED,REMOTE) +
LOCAL,REMOTE + (LOCAL,MERGED) / (REMOTE,MERGED) + (BASE,LOCAL) / (BASE,REMOTE)`: five tabs, the
first with the current version, the base and the incoming version above the result.
`foreign_code/merge_layout.vim` is the command of neovim that the tool `vimdiff` of git generates
for that layout, which `nvim -f -c` runs with the current version, the base, the incoming version
and the result in that order.

Its setting `position` is the invocation that opens a file at a line, with the placeholders `@file@`
and `@line@`, such as the inverse search of a plugin into a running neovim, and its interface
offers it as its `position`. None by default, since neovim alone opens a position only in a new
instance inside a terminal.

Where its user has a theme, `flavors.(flavor).appearance.theme`, bound with the exception the node
of the editor states in `appearance.theme`, the program of the account is the package wrapped with
`--cmd 'set runtimepath^=<palette>'`, a directory of the store with the colorscheme `palette`,
`foreign_code/palette.lua` filled with the palette of the theme: the background of the mode, the
groups of the text, the selection, the diagnostics and the differences, and the sixteen colors of
its terminal. Its plugin, `foreign_code/activation.lua`, applies that colorscheme when neovim has
started only where the configuration of the account has named none, so a configuration with a
colorscheme of its own retains it, and the colorscheme `palette` stays at hand for `:colorscheme`.
The palette lives in neither `.local/share/nvim` nor `.config/nvim`. Without a theme, or with an
exception that is `null`, neovim runs its package unchanged.

It supports the interface `linux` of the system and offers its realization in the channels `applications`,
`home` and `shell` of that interface, its desktop entry, `nvim.desktop`, in the channel
`applications`, beside its command, and the bindings of its keys as code of zsh in the channel
`shell`. Its aliases reach the shell of the account through its interface, `aliases`.
