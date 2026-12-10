# Clients

The port `flavors.(flavor).applications.mail.clients`, an `Option`: the clients of the mail of a
person, a list of adapters side by side: its node selects them by their names in `adapter`, such as
`adapter = [ "neomutt" ];`, and keeps the settings of each under `adapters.<name>`, and every
adapter it selects is an instance of its own at `adapters.<name>`. Every client reads the accounts
of the mail and the theme of the appearance of its user, `flavors.(flavor).appearance.theme`, where
the flavor has one. Where the look of the clients differs from every other program of their user,
the node states the exception in its setting `appearance`, such as
`appearance.theme.palette.accent`, which every adapter lays over the theme it reads.

It is a role, so its node in a flavor is the value for every user, and `preferences.(user)` states
the clients of one user.
