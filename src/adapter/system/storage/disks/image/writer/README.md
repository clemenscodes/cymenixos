# Writer

The part `writer` of the adapter `image`: the program `disk-image` with the text the adapter
writes for its machine and the tools that text calls, `coreutils`, `fakeroot`, `gnused`, `nix`, which registers the paths of the store, and
`util-linux`, none of them a tool of a format. It takes the generation of the machine, the size of the
disk and, maybe, a file that names one path of the store on every line, a file with a passphrase
and a program that changes the tree of the root before it is written, and writes the disk in the
current directory.
