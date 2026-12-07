# Standard hierarchy

The part of the file hierarchy of a flavor of the platform Linux that never changes: the loader of
the platform, the files of network data and of the release, the directories of programs below
`/usr`, the public directories, the links of the merged `/usr`, and `/etc/mtab`, a link to
`../proc/self/mounts`, the table of mounts of the kernel, which `fusermount3` reads to unmount
what an account mounted.
