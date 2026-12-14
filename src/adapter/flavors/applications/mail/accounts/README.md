# Accounts

The port `flavors.(flavor).applications.mail.accounts.(account)`, an `Option`: every account of
mail of an account, an entry without an adapter, which the synchronization and every client of the
mail read. An account states its `address`, the `display_name` its mail is sent under, its
`login` and its `servers`. The collection names the `default_account`, the account mail is sent
from where the account names none.

The `login` names the `name` of the account at the servers and the `password`, the secret
of the password, such as `password = ./password;` beside the setting. Every adapter that
reads the account offers it as the secret `mail/(account)/password` of the account, which the
adapter of the secrets that claims it places below the directory of the account, and reads it
there while the session runs, so no password enters the store.

The `servers` are the server of the `submission`, port 465 unless it states another, and of the
`retrieval`, port 993 unless it states another. Each server states its `encryption`:
`implicit_tls`, the default, encrypts the connection from its first byte, as the ports 465 and 993
expect, and `starttls` connects in plain text and turns on TLS before the login, as the ports 587
and 143 expect, so a server of STARTTLS also states its port. No server is reached without
encryption. The `authentication` of a server names the `mechanism` of SASL the password is sent
with there, `login` or `plain`, and without a mechanism every program picks one the server offers.

It is a role, so its node in a flavor is the value for every user and an entry of
`preferences.(user)` states the accounts of one user.
