# Account homes

The homes of the accounts, from the offers of the channel `home`. `account_homes` takes the offers
an adapter reads from that channel, each with the `entry_names` of its provider, and groups their
values by the name of the account, the entry `user`, in the order of the offers, so every reader of
the homes of the accounts, such as the persistence, the services of the accounts and the secrets,
reads them the same way. An offer of a provider outside the entries of an account reaches no home.
