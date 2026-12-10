# The fixture of recursion

A small tree of storage: pools with partitions, a subpool below a partition, volumes below the
subpool with a file system each, and the key `subpool` below a volume, a recursion to the subpool.
A port `mounts` beside the pools reads the file system of every volume at every depth and receives
their contributions. `machine` states a configuration three recursions deep, with a volume named
`root` both at the first and at the second depth.
Every subpool and every volume also reads the subpool or the volume that encloses it through
`type.enclosing` and states its path as `enclosure`, or `null` where nothing encloses it.
