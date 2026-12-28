# Preferences

The port `preferences.(user)`: what every user prefers, beside `system` and `flavors`. A change of
an entry changes nothing of the system and needs no migration, and every node below an entry belongs
to its user. An entry exists only for a user that `system.users.accounts` names. Its keys are the
keys of the roles below `flavors.(flavor)`, the ports with the marker of an account, such as
`preferences.alice.applications.terminal` for the role
`flavors.(flavor).applications.terminal`, and a key of a port of the machine is an
error. An entry and every field of it are optional.

For every flavor and every user, with or without an entry, the role of the flavor is bound with the
entry of the user: the entry is put over the value of the flavor key by key, and a field the entry
states wins. Every bound role is an instance at `preferences.<user>.flavors.<flavor>.<role>`, such
as `preferences.alice.flavors.desktop.applications.terminal.adapters.kitty`.

The roles of every user offer its home in the channel `home` of the interface `linux`, every path
below the home:

- `programs`, the packages of the user;
- `files`, each a path, a source and a mode, `links`, each a path and its target, and
  `directories`, each a path and a mode;
- `session.variables`, the variables of the sessions of that user alone, each a name and a value,
  and `session.services`, the services of that user, `login`, which start at its first login, and
  `graphical_session`, which start once its graphical session runs;
- `activation`, the invocations that run with the rights of the user after the publication of its
  home, in the order of the list;
- `persistence.directories` and `persistence.files`, the paths of the home that outlive a start of
  an ephemeral root.

A user has nothing to implement, so the port has no adapter. The platform realizes the files, the
links, the directories, the programs, the variables and the activation of every user in every flavor,
as it realizes every flavor, and an adapter of the machine that needs the services or the persistence
of every user reads them from the channel `home` through the dependency `type.realizations`.
