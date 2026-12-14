# The fixture of the roles

A small tree with roles and preferences: the users with their accounts, the flavors with the roles
`appearance.theme`, with the adapter `catppuccin`, and `applications.terminal`, with the adapter
`kitty`, which depends on the theme of its user and offers a file of the home of its user in the
channel `home`, the ports of the machine `session.greeter`, with the adapter `greetd`, which
depends on the terminal of every user, `session.services`, with the adapter `runner`, which reads
the channel `home` and groups the files by the name of the user, and `system.archive`, with the
adapter `tape`, which reads the same channel and groups the files by the names of the flavor and
the user, and the preferences, whose entries the accounts admit, which bind the roles of the
flavors.
`machine` is a configuration of it with alice and bob.
