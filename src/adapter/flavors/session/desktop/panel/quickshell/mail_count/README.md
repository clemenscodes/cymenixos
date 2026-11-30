# Mail count

The part `mail_count` of the adapter `quickshell`: the program `qs-mail`, which the panel calls to
show the new mail of the person. It counts every new message in the inbox of every account below
the `mailbox_directory` it receives, relative to the home, the directory the synchronization of the
mail of the person states, none where the person has no synchronization, and prints the count with a mailbox, nothing where there is none, and
the class `mail`. Its text in the format of bash is `foreign_code/qs-mail.sh`.
