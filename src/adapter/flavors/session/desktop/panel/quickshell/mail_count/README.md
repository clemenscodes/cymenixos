# Mail count

The part `mail_count` of the adapter `quickshell`: the program `qs-mail`, which the panel calls to
show the new mail of the account. It counts every new message in the inbox of every account below
the `directory` of every mailbox it receives, relative to the home, the mailboxes the
synchronizers of the mail of the account offer through their interface, none where the account has
no synchronization, and prints their sum with a mailbox, nothing where there is none, and the class
`mail`.

A mailbox with an `announcement` announces its new mail: where its count rose since the previous
call, `qs-mail` sends the `summary` and the `body` of the announcement through the `sender` it
receives, the sender of the notifications the panel serves. It retains the previous count of such a
mailbox below `$XDG_RUNTIME_DIR/qs-mail`, so its first call after a login announces nothing. Its
text in the format of bash is `foreign_code/qs-mail.sh`.
