# transition_adapter_account_database_etc_files

The adapter of the port `account_database` that writes `/etc/passwd`, `/etc/group` and
`/etc/shadow`, every account with its own group of its identifier, a locked password where it has
no hash, and creates the home of every account that lacks one, owned by it.
