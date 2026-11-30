# Clients

The port `flavors.(flavor).applications.mail.clients.(client)`, an `Option`: every client of the
mail of a person, each an entry with its adapter, side by side. Every client reads the accounts of
the mail and the theme of the appearance of its user, `flavors.(flavor).appearance.theme`, where
the flavor has one. A client whose look differs from every other program of its user states the
exception in its setting `appearance`, such as `appearance.theme.palette.accent`, which every
adapter lays over the theme it reads. It is a role, so its node in a flavor is the value for every
user and an entry of `preferences.(user)` states the clients of one user.
