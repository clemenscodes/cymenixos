# The argument package

A package whose program starts with the arguments it receives, for a package of nixpkgs that takes
no arguments of its own, such as `teams-for-linux` and `bitwarden-desktop`. It links the package
and wraps its program, the `command` below `bin`, so every argument comes before those of its
caller. A package without arguments stays as it is.
