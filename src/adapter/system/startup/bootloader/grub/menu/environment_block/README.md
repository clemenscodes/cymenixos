# Environment block

The program `boot-environment` receives the empty environment block of GRUB and the file of the
block, and empties that file. It writes nothing where the block is empty already, which it is after
every ordinary start, since GRUB empties it itself. Where the content differs, it overwrites the
bytes of the file, so the file system allocates nothing and a loss of power cannot damage a FAT, and
it writes a new file only where none of that size exists. Every write reaches the disk before the
program ends. It writes nothing where the directory above that of the block is absent.
