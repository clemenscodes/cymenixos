# The fixture of the roles

A small tree with roles and preferences: the users with their accounts, the flavors with the roles
`appearance.theme`, with the adapter `catppuccin`, and `applications.terminal`, with the adapter
`kitty`, which depends on the theme of its user and contributes a file to the home of its user,
the ports of the machine `session.greeter`, with the adapter `greetd`, which depends on the
terminal of every user, `session.services`, with the adapter `runner`, which receives what the
roles of every user contribute to the preferences, and `system.archive`, with the adapter `tape`,
which receives the same below the names of the flavor and the user, and the preferences, whose
entries the accounts admit, which bind the roles of the flavors and receive the files of a home.
`machine` is a configuration of it with alice and bob.
