# The module system

The module system knows no machine. It is the port, the adapter, the structure, the field, the
types of places, the contribution, the cost, the record of a value and its filling with defaults,
as `docs/ARCHITECTURE.md` states. Every concept is a directory of its own, and `default.nix`
gathers them into one value. Its code reaches `builtins` alone.
