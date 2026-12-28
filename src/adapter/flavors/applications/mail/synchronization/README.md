# Synchronization

The port `flavors.(flavor).applications.mail.synchronization`, an `Option`: the synchronizers of the
accounts of the mail of an account with their servers, a list of adapters side by side: its node
selects them by their names in `adapter`, such as `adapter = [ "isync" ];`, and retains the settings
of each under `adapters.<name>`, and every adapter it selects is an instance of its own at
`adapters.<name>`.

Its setting `default_synchronizer` names one of the adapters it selects, or none: the synchronizer
every client of the mail reads, while every panel receives the mailbox of every synchronizer. Every
adapter states in the field
`default_selection` of its interface whether it is that one, and where the node selects one adapter alone and
names none, that adapter is the default. A port that needs it reads the port as a map from the name
of every adapter to its interface and takes the default through `module_system.selection`.

Every synchronizer retains a copy of every mailbox below the `mailbox_directory` of the node,
relative to the home, or, where it states none, below the directory its adapter retains mail in, and synchronizes it at every `interval`,
ten minutes unless it states another. The `retention` names the count of `messages` it retains of
every mailbox, the newest ones, and without a count it retains every message. The `push` names the
`folders` a synchronizer watches on the server, so a message that arrives there is synchronized at
once instead of at the next interval, none by default, and the `notification` of the desktop at
such an arrival, its `summary` and its `body`; without a summary the desktop receives no
notification. Its interface offers the mailbox directory, relative to the home, the `announcement` of new mail,
its `summary` and its `body`, none where a center of the notifications announces it, which a panel
reads to count and announce the mail, and whether it is the default. It sends no mail: the submission is the port
`flavors.(flavor).applications.mail.submission`, so a synchronizer knows no program that submits. It reads
no agent of the keys: the agent reads the desktop, which receives the chords of the clients of the
mail that read the synchronizers, so the dependency would close a cycle.

It is a role, so its node in a flavor is the value for every user, and `preferences.(user)` states
the synchronizers of one user.
