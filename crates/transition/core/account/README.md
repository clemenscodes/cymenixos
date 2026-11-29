# transition_core_account

The domain of the accounts of a machine: every account with its name, its home and the source of
its password, and the allocation of their identifiers. An identifier is allocated once and kept,
so a new allocation keeps the identifier of every account the previous one knows and gives every
new account the lowest free identifier from 1000 on.
