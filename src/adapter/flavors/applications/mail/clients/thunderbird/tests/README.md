# The cases of thunderbird

Every case assembles the machine of the cases of the roles with the accounts of mail of alice and
the adapter `thunderbird` as the client `daily_client`, without a synchronization, and reads what
alice receives: the name of the profile is required and names the directory of the preferences,
the key that starts thunderbird, the directory that persists, and the effect of the accounts and
of the default account on the preferences.

No case builds a file. A case compares the store path of `user.js` with the path of a file whose
text is the preferences the case expects for its accounts, its default account and its theme, so
two paths agree only where the texts agree.
