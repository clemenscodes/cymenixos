# transition_adapter_state_store_file_system

The adapter of the port `state_store`: the entries the last activation managed, already expanded,
and the allocation of the identifiers of the accounts in `/var/lib/cymenixos`, which survive a
start, and the link to the current generation in `/run/cymenixos`, which a start forgets. The
managed entries are a list of JSON in `configuration.json`, every entry a `link`, a `file` or a
`directory`, since a mirror is recorded as its expansion and never as itself, and a file records
its capabilities as their text where it has any.
Every document is written as a draft beside it, synchronized to the disk, renamed over the document
and followed by a synchronization of its directory, so a machine that loses its power at any
moment finds the old document or the new one, never an empty one.
