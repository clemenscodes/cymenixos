# The module system

The module system knows no machine. It is the port, the adapter, the cardinality, the presence, the structure, the
field, the types of settings and of places, the contribution, the marker, the cost, the record of
a value and its filling with defaults, the overlay of a value over a base, the table of a list, the
errors, the tree of ports read from directories, the reference that describes a tree as plain data,
and the check of a configuration against that
tree, as `docs/ARCHITECTURE.md` states. Every concept is a directory of its own, and `default.nix`
gathers them into one value. Its code reaches `builtins` alone.
