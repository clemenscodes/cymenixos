# Writer

The part `writer` of the adapter `optical_image`: the program `optical-image` with the text the
adapter writes for its machine and the tools that text calls, `coreutils`, `fakeroot`, `gnused`
and `xorriso`, which writes the file system ISO 9660 of the disc, while the file system of the
root comes from the writer its file system states. It takes the generation of the machine, the
capacity of the disc and, maybe, a file that names one path of the store on every line, and
writes the image of the optical disc in the current directory.
