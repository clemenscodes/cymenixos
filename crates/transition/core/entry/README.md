# transition_core_entry

The domain of managed entries: the entries a generation states, the entries the previous
generation managed, and what is at every path now. An entry is a path and its content: a link
with its target, a file with its source in the store, its mode and, for a privileged program, its
capabilities, a directory with its mode, or a mirror of a source directory. A mirror expands into
a directory and one link for every entry name of its source, and an entry stated below a mirror
replaces the link of the mirror at that path. A synchronization decides which entries to place and
which to remove, and it never fails: a switch replaces every managed path completely, whatever a
account changed by hand, and removes every link and file the new generation no longer manages. A
directory is never removed, since its content is state.

The capabilities of a file are read from the text that `cap_from_text` of libcap reads, such as
`cap_net_raw+ep`: clauses divided by spaces, each a list of capability names or `all`, then the
operators `=`, `+` and `-`, each with the flags `e`, `i` and `p`. They are the effective, the
inheritable and the permitted set. A file raises either all of its capabilities into the effective
set or none, so an effective set that names some of them and not the others is an error, as
`setcap` refuses it. They display as text that reads back into the same capabilities, such as
`cap_net_raw=ep`.
