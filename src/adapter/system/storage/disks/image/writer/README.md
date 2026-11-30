# Writer

The part `writer` of the adapter `image`: the program `disk-image` with the text the adapter
writes for its machine and the tools that text calls, `btrfs-progs`, `coreutils`, `e2fsprogs`,
`fakeroot`, `gnused` and `util-linux`. It takes the generation of the machine, the size of the
disk and, maybe, a file that names one path of the store on every line, and writes the disk in
the current directory.
