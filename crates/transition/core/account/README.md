# transition_core_account

The domain of the accounts of a machine: every account with its name, its home, the source of its
password and the groups it is a member of, and the allocation of their identifiers. An identifier is
allocated once and retained, so a new allocation retains the identifier of every account the previous one
knows, gives every new account of an account the lowest free identifier from 1000 on, and every new
account of a service, then every new group that is not the group of the account of an account, the highest
free identifier below 1000 and above 0, which belongs to root alone. A fixed identifier that another
account already has, in the previous allocation or as a fixed identifier of its own, is an error, so the
files of an existing home never change their owner, and so is an account of a service or a group
once no identifier below 1000 is free.
