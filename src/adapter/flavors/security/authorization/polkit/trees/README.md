# Trees

The script that places the grants of trees of files as POSIX ACLs at every activation. `text` takes
the access of every grant to a tree, its `path`, the `account` of its principal and its
`permissions` in the text of `setfacl`, such as `rX` for `read`, and yields a script that first
removes every ACL from every tree the previous activation named in `state_file`,
`/var/lib/cymenixos/file_trees`, then gives every tree an entry for every account, on the tree,
on everything below it and as the default of every directory below it, so a new file inherits it,
and names the trees in `state_file` again. A tree that does not exist yet keeps no entry, and the
script reports that on the standard error.
