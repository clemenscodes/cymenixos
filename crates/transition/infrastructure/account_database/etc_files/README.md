# transition_infrastructure_account_database_etc_files

The adapter of the port `account_database` that writes `/etc/passwd`, `/etc/group`,
`/etc/shadow`, `/etc/subuid` and `/etc/subgid`: every account with its own group of its
identifier, every group with its members, and a locked password where it has no hash. It writes
every file beside its path, created with its mode from the start, so `/etc/shadow` is never
readable by others even for a moment, syncs it, and renames it over its path. Every
account of an account from the identifier 1000 on receives its `subordinate_range`, the 65536
identifiers of users and of groups its user namespaces map, such as those of a rootless engine of
containers: the range of the identifier 1000 starts at 100000, and each following one starts where
the range of the identifier before it ends, so a range stays the same as long as its identifier
does. The adapter also creates the home of every account of the machine that lacks one, owned by it,
and takes over a home that root owns, such as one a copy of a deployment created first;
the home of a service is never created, since it names a directory its service owns or none.
