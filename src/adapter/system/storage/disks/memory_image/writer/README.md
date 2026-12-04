# Writer

The part `writer` of the adapter `memory_image`: the program `memory-image` with the text the
adapter writes for its machine and the tools that text calls, `coreutils`, `cpio`, `fakeroot`,
`findutils`, `gnused`, `gnutar` and `nix`, whose `nix-store` registers the closure in the store
of the root, while the file system of the root comes from the writer its
file system states. It takes the generation of the machine, the capacity of the image and, maybe,
a file that names one path of the store on every line, and writes the archive of the image in the
current directory.
