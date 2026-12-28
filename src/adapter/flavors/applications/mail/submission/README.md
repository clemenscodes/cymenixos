# Submission

The port `flavors.(flavor).applications.mail.submission`, an `Option`: the submitters of the mail
of an account, the programs that hand a message to the server of the submission of its account, a
list of adapters side by side: its node selects them by their names in `adapter`, such as
`adapter = [ "msmtp" ];`, and retains the settings of each under `adapters.<name>`, and every adapter
it selects is an instance of its own at `adapters.<name>`. Every submitter reads the collection of
the accounts of the mail, `flavors.(flavor).applications.mail.accounts`.

Its setting `default_submitter` names one of the adapters it selects, or none: the submitter every
client of the mail and the version control send through. Every adapter states in the field
`default_selection` of its interface whether it is that one, and where the node selects one adapter alone and
names none, that adapter is the default. A port that needs it reads the port as a map from the name
of every adapter to its interface and takes the default through `module_system.selection`.

Its interface offers the `program` that submits, a path that reads a message on its standard input
as `sendmail` does and takes the address of the account to send from after `-a`, and whether it is
the default. The submission is apart from the synchronization of the mail, so an account that sends
mail without a copy of the mailboxes on the machine, or retains that copy without sending, states one
of them alone, and the clients of the mail and the version control know no submitter by its name.

It is a role, so its node in a flavor is the value for every user, and `preferences.(user)` states
the submitters of one user.
