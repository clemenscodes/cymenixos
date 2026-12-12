# Isync

The adapter `isync` of the port `flavors.(flavor).applications.mail.synchronization`:
the mail of every account of the mail of its user, synchronized with mbsync, submitted with msmtp
and indexed with notmuch, in the home of its user with OpenSSL and the list of media types of
`mailcap`. Every account has its own maildir below the mailbox directory of the port, readable by
its user alone, and its password is the output of `cat` of coreutils over the password file of its
login, such as a secret decrypted for the session. A relative password file is below the home of
the user, so msmtp and mbsync read it from every directory they start in.

`.config/isyncrc` synchronizes every mailbox of every account in both directions over IMAPS,
creates and expunges on both sides and keeps up to 10000 messages. `.config/msmtp/config` submits
over TLS, with the default account of the accounts as its default. `.config/notmuch/default/config`
indexes the mailbox directory, tags new mail `unread` and `inbox`, keeps the flags of the maildirs
in step, and names the address of the default account as the primary one and every other address
beside it. The service `mail_synchronization` runs mbsync over every account at every interval of
the port and goes on after a run fails. For every account the service `imapnotify_<address>` runs
goimapnotify over `.config/imapnotify/imapnotify-<address>-config.json`, which waits on the inbox,
synchronizes all mail as soon as a message arrives, then indexes it with the program
`mail_arrival` and notifies the desktop. In the name of the file and the service, `@` is `-`. Both
start at the first login of the user.

The text of each file lives in `foreign_code` in the format of its tool, `account.isyncrc`,
`account.msmtprc` and `notmuch.ini`, with a placeholder such as `@address@` for every value of an
account. The mailbox directory persists on a machine whose root is erased at every start. Every
session of the user names the queue of msmtp, its log, the configuration of notmuch and the
directory of nmbug. Its interface offers the mailbox directory, relative to the home, and `msmtp`
as the program that submits.
