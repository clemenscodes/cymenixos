# Walk

The walk of the tree of ports. It reads the `roots` it is given, such as `system`, `flavors` and
`preferences`, of every source, the `src/adapter` of CymenixOS and that of every consumer, merges
them into one tree of directories, and hands it to the tree of the module system. A directory with
a `default.nix` is imported with the `arguments` it is given, which are `cymenixos` alone, whose
`ports` is the tree itself, so every declaration names the ports it needs by their value. The walk
enters every scope and every port and never an adapter or a recursion, and it skips the
directories `foreign_code` and `tests`. A directory that two sources declare is a collision. Every
directory has the text of its `README.md` as its `description`, read from the first source that
has one, or `null` where none has. It is the only code of the module system that reads a
directory, and it reads only the sources it receives.
