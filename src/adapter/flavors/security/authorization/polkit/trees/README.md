# Trees

The script that writes the grants of trees of files as POSIX ACLs at every activation. `text` takes
the access of every grant to a tree, its `path`, the `owner` of the tree, the account that owns it
or `root` for a tree of the machine, the `account` of its principal and its `permissions` in the
text of `setfacl`, such as `rX` for `read`, and yields a script that first removes every ACL from
every tree the previous activation named in `state_file`, `/var/lib/cymenixos/file_trees`, then
gives every tree an entry for every account, on the tree, on everything below it and as the
default of every directory below it, so a new file inherits it, and names every tree with its
owner in `state_file` again. A tree that does not exist yet retains no entry, and the script reports
that on the standard error.

The script starts as root, but it reaches every tree only through `setpriv` with the rights of
its owner, its groups among them: the test of its existence and `find`. So every component of the
path of a tree an account owns is resolved with the rights of that account, and a link the
account writes anywhere on that path reaches nothing the account could not change itself, while
a tree of the machine stays a matter of root.

`find -P` walks the tree without following a link and prunes every entry the owner does not own,
so `setfacl --physical` changes, and removes, the entries of the owner alone and never follows a
link. An entry someone else creates in the tree, such as a file bob writes with a grant of
`write`, is skipped, never an error, so it never breaks the activation of the machine: it takes
its entries from the default ACL of the directory of the owner it lives in.
