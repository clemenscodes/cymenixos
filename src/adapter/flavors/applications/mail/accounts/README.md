# Accounts

The port `flavors.(flavor).applications.mail.accounts.(account)`, an `Option`: every account of
mail of a person, an entry without an adapter, which the synchronization and every client of the
mail read. An account states its `address`, the `display_name` its mail is sent under, its
`login` with the `name` of the person at the servers and the `password_file`, the file the
password is read from while the session runs, so no password enters the store, and its `servers`:
the server of the `submission`, port 465 unless it states another, and of the `retrieval`, port
993 unless it states another. The collection names the `default_account`, the account mail is
sent from where the person names none.

It is a role, so its node in a flavor is the value for every user and an entry of
`preferences.(user)` states the accounts of one user.
