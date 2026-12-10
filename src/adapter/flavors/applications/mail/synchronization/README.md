# Synchronization

The port `flavors.(flavor).applications.mail.synchronization`, an `Option`: the synchronizers of the
accounts of the mail of a person with their servers, a list of adapters side by side: its node
selects them by their names in `adapter`, such as `adapter = [ "isync" ];`, and keeps the settings
of each under `adapters.<name>`, and every adapter it selects is an instance of its own at
`adapters.<name>`.

Its setting `default_synchronizer` names one of the adapters it selects, or none: the synchronizer
every client of the mail, the version control and the panel read. Every adapter states in the field
`default` of its interface whether it is that one, and where the node selects one adapter alone and
names none, that adapter is the default. A port that needs it reads the port as a map from the name
of every adapter to its interface and takes the default through `module_system.selection`.

Every synchronizer keeps a copy of every mailbox below the `mailbox_directory` of the node,
`.local/share/mail` of the home unless it states another, and synchronizes it at every `interval`,
ten minutes unless it states another. Its interface offers the mailbox directory, relative to the
home, the program that submits mail, which the clients of the mail send through, and whether it is
the default.

It is a role, so its node in a flavor is the value for every user, and `preferences.(user)` states
the synchronizers of one user.
