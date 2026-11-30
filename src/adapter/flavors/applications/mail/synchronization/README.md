# Synchronization

The port `flavors.(flavor).applications.mail.synchronization`, an `Option`: the synchronization
of every account of the mail of a person with its servers. Its adapter keeps a copy of every
mailbox below the `mailbox_directory`, `.local/share/mail` of the home unless it states another,
and synchronizes it at every `interval`, ten minutes unless it states another. Its interface
offers the mailbox directory, relative to the home, and the program that submits mail, which the
clients of the mail send through.

It is a role, so its node in a flavor is the value for every user and an entry of
`preferences.(user)` states the synchronization of one user.
