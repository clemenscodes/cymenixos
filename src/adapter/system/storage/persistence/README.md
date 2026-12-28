# Persistence

The port `system.storage.persistence`: the state of the machine that persists while the rest of
the root is renewed. Its `location` is the file system it persists to, named by its pool, its
partition, its volume where the partition is a subpool, and its subvolume where the file system
has subvolumes. Its `directories` persist on it, each with its path, its mode and its `owner`, none by default, the
account that owns a directory below its home, such as the checkouts of an account, and its `files`,
each with its path and its `directory`, whose `mode` is 0755 by default. It reads the file systems
of the partitions and of the volumes, each under the names of its pool, its partition and its
volume, to find the mount point of its location.

Its adapter also reads the home of every user in every flavor from the channel `home` of the
interface `linux`, and retains the paths of every home that the roles of
its user name in `persistence.directories` and `persistence.files` on the same location, each a
path below the home that belongs to its user.

Its adapter also reads the `directories` and `files` that other adapters persist from the channel
`persistence`, such as the state of the
connection of the network, in the same form as its settings.

Its interface states its `directories`, the path of every directory it persists, and its
`installation`: the `probe` and the `creation` of every directory the
persistence retains on its location, below the root they receive, such as `/mnt` during an
installation, and its `mount`, none by default, which binds every retained directory below that root
as a start does, so an installation writes into the location what it writes at a retained path.
