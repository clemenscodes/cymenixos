# transition_infrastructure_state_store_file_system

The adapter of the port `state_store`: the entries the last activation managed, already expanded,
and the allocation of the identifiers of the accounts in `/var/lib/cymenixos`, which survive a
start, and the link to the current generation in `/run/cymenixos`, which a start forgets. The
managed entries are a list of JSON in `configuration.json`, every entry a `link`, a `file` or a
`directory`, since a mirror is recorded as its expansion and never as itself, and a file records
its capabilities as their text where it has any.
Every document is written as a draft beside it, synchronized to the disk, renamed over the document
and followed by a synchronization of its directory, so a machine that loses its power at any
moment finds the old document or the new one, never an empty one.

It reads the tree the start runs on from `/var/lib/cymenixos/tree`, the path the initial file
system in RAM wrote there once it mounted that tree as the root, and no tree where the file is
absent.

It reads the locations of the packages from `/var/lib/cymenixos/packages.json`, and below a root,
such as the root of an installation at `/mnt`, from the same path below that root, the locations the
hierarchy of the installed machine wrote there.
