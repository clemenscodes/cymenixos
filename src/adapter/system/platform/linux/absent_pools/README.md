# Absent pools

What a start does with a pool whose disk is absent. `dispensable_pools` reads the offers of the
channel `early` and yields the pools the machine can go without. The configuration decides that,
never a list by hand: a pool is dispensable where none of its `mount_points` is the root, a directory
of the system such as `/nix`, `/var` or `/home`, or contains one of the `required_paths`, such as the
location of the persistence and the swap file. A pool that states no mount point is required.

`pool_invocation` puts the work of a dispensable pool, its unlocking, its assembly and its mounts,
into a program of its own that ends at the first error, so the start waits for the disk once. Where
it fails, `pool-cover` covers every mount point of the pool with an empty, read-only file system of
memory whose source is `absent-<pool>`, so nothing writes to the root in its stead, and prints which
pool is absent. The invocation has the necessity `none`, so the start goes on.

`presence_invocations` yields the check a service or a task runs before its program: where a path it
names is below such a cover, it ends with an error that names the path and the pool, and
records it among the omissions of the start. With `service_control`, the `sv` of runit, it also takes the
service down, so its supervision never repeats a start that cannot succeed before the machine starts
again. The paths are
those it states in `paths` and every path in its arguments and its environment outside the
directories of the system. A path that a program reads from a file of its own is not visible here,
so such a service states it in `paths`.
