# Neovim

The adapter `neovim` of the port `flavors.(flavor).applications.text.editors.(editor)`: neovim, from
the package of its settings, `neovim` of nixpkgs by default, a program of the person, started as
`nvim` from `nvim.desktop`. Where its setting `configuration_directory` names a directory,
`.config/nvim` of the home is a link to it, so a checkout of the configuration stays writable and a
change takes effect at the next start, with no new generation. The aliases `nvim`, `vim` and `vi` of
the shell of the person run the `nvim` of its package. As the default editor of the collection,
its command `nvim` is the one the associations of the person name in `EDITOR`, and it opens executables, objects and
every file of an unknown type. Its state, its data and its cache, `.local/state/nvim`,
`.local/share/nvim` and `.cache/nvim`, persist on a machine whose home is erased at every start.

It shows a text inside a terminal. It compares two files as the tool `nvimdiff` of git did, read
only with the revision beside the original: `nvim -R -f -d -c "wincmd l"`. It merges three in the
layout of the former configuration of git, `(LOCAL,BASE,REMOTE) / MERGED + (LOCAL,MERGED,REMOTE) +
LOCAL,REMOTE + (LOCAL,MERGED) / (REMOTE,MERGED) + (BASE,LOCAL) / (BASE,REMOTE)`: five tabs, the
first with the current version, the base and the incoming version above the result.
`foreign_code/merge_layout.vim` is the command of neovim that the tool `vimdiff` of git generates
for that layout, which `nvim -f -c` runs with the current version, the base, the incoming version
and the result in that order.
