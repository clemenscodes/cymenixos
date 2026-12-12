# Isync

The adapter `isync` of the port `flavors.(flavor).applications.mail.synchronization`:
the mail of every account of the mail of its user, synchronized with mbsync, submitted with msmtp
and indexed with notmuch, in the home of its user with OpenSSL and the list of media types of
`mailcap`. Every account has its own maildir below the mailbox directory of the port, readable by
its user alone, and its password is the output of `cat` of coreutils over the password file of its
login, such as a secret decrypted for the session. A relative password file is below the home of
the user, so msmtp and mbsync read it from every directory they start in.

`.config/isyncrc` synchronizes every mailbox of every account in both directions, creates and
expunges on both sides and keeps as many messages of every mailbox as the retention of the port
counts, or every message, `0`, without a count. It reaches the server of the retrieval over
IMAPS where its encryption is `implicit_tls` and through STARTTLS where it is `starttls`.
`.config/msmtp/config` submits over TLS, with `tls_starttls` on for a server of STARTTLS, and the
default account of the accounts as its default. The mechanism of the authentication at the
server of the retrieval is `AuthMechs` of mbsync, `LOGIN` or `PLAIN`, and the one at the server of
the submission is `auth` of msmtp, `login` or `plain`; without one, mbsync takes every mechanism the
server offers, `*`, and msmtp picks one itself, `on`. `.config/notmuch/default/config` indexes the
mailbox directory, tags new mail `unread` and `inbox`, keeps the flags of the maildirs in step, and
names the address of the default account as the primary one and every other address beside it,
and decrypts with `gpg` of the path. It reads no agent of the keys, since the agent reads the
desktop, which receives the chords of the clients of mail that read the synchronizers, so the
dependency would close a cycle.

The service `mail_synchronization` runs mbsync over every account at every interval of the port
and goes on after a run fails. Where the push of the port names folders, the service
`imapnotify_<address>` of every account runs goimapnotify over
`.config/imapnotify/imapnotify-<address>-config.json`, which waits on those folders over TLS,
through STARTTLS where the server asks for it, with the certificate of the server verified, and
synchronizes all mail as soon as a message arrives. Then the program `mail_arrival` indexes it and,
where the notification of the push has a summary, notifies the desktop with that summary and its
body through `notify-send` of libnotify. The program is no interface of the port of the
notifications, since the panel reads the synchronizers of mail and the notifications read the panel,
so a dependency of isync on the notifications would close a cycle. In the name of the file and the
service, `@` is `-`. Every service starts at the first login of the user.

The text of each file lives in `foreign_code` in the format of its tool, `account.isyncrc`,
`account.msmtprc` and `notmuch.ini`, with a placeholder such as `@address@` for every value of an
account. The mailbox directory persists on a machine whose root is erased at every start. Every
session of the user names the queue of msmtp, its log, the configuration of notmuch and the
directory of nmbug. Its interface offers the mailbox directory, relative to the home, and `msmtp`
as the program that submits.
