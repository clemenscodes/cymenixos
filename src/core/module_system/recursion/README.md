# Recursion

A recursion is the declaration of a child of a port that is an ancestor port again, so the port
is declared once and a configuration nests it to any depth. `recursion` takes the port by its
value, such as `ports.system.storage.pools.partitions.subpool`, and its directory names the key at
which a configuration states the port again: the directory `subpool` below the port
`system.storage.pools.(pool).partitions.(partition).subpool.volumes.(volume)` lets a volume state
`subpool.volumes.(volume)` once more, as in
`pools.system.partitions.disk.subpool.volumes.vault.subpool.volumes.root.filesystem`.

The port it names is an ancestor of its directory or the port directly above it, and the tree
reports any other port as a recursion placement. The walk of the tree never enters a recursion, so
the tree stays finite and only a configuration recurses, as deep as it states the key. A
configuration ends the recursion where it leaves the key out, so the key of a recursion is never
required, whatever the presence of the port it names.
