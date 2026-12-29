# Home Manager modules

A file with `mutable = true` is a real copy that its program may change, and every activation writes
the declared content again.

- Home Manager folds the files of `xdg.configFile` and `xdg.dataFile` into `home.file`, so
  `mutableFiles` reads that list alone.
- `mutableFileCleanup` removes every mutable target before Home Manager links. Home Manager would
  otherwise back up each real file on every switch, even an unchanged one, because it does so before
  it compares the contents, and `force` does not prevent that. The entry runs after the write
  boundary, because it removes files.
- The option is declared with `recursiveUpdate`, since `mergeAttrs` merges one level and would lose
  one of the two options below `xdg`.
