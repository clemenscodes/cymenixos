# Isync

The adapter `isync` of the port `flavors.(flavor).applications.mail.synchronization`:
the mail of every account of the mail of its user, synchronized with mbsync and indexed with
notmuch, in the home of its user with OpenSSL and the list of media types of
`mailcap`. Every account has its own maildir below the mailbox directory of the port, `.local/share/mail` where the port names none, readable by
its user alone, and it offers the `password` of its login as the secret `mail/(account)/password` of
the account in `secrets` of its home. The password is the output of `cat` of coreutils over the
path where the adapter of the secrets that claims it writes it, below the directory of the account. It submits no mail: that is the port `flavors.(flavor).applications.mail.submission`.

`.config/isyncrc` synchronizes every mailbox of every account in both directions, creates and
expunges on both sides and retains as many messages of every mailbox as the retention of the port
counts, or every message, `0`, without a count. It reaches the server of the retrieval over
IMAPS where its encryption is `implicit_tls` and through STARTTLS where it is `starttls`. The
mechanism of the authentication at the server of the retrieval is `AuthMechs` of mbsync, `LOGIN`
or `PLAIN`; without one, mbsync takes every mechanism the server offers, `*`. `.config/notmuch/default/config` indexes the
mailbox directory, tags new mail `unread` and `inbox`, retains the flags of the maildirs in step, and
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
body through the `sender` of the center of the notifications of its user,
`flavors.(flavor).session.desktop.notifications`, which isync reads as an option.

Every panel of its user, `flavors.(flavor).session.desktop.panel`, receives the mailbox directory
of isync, where the panel counts the new mail. Where the user has no center of the notifications
and the push of the port names folders and a summary, the mailbox states that summary and that
body as its announcement, and `mail_arrival` sends nothing, so a panel that serves the
notifications itself announces the new mail with the same texts; beside a center the mailbox
states no announcement. Either way every new mail yields exactly one notification. isync gives
the panel its mailbox instead of the panel reading isync, since isync reads the center of the
notifications, which every panel reads as well. In the name of the file and the
service, `@` is `-`. Every service starts at the first login of the user.

The text of each file lives in `foreign_code` in the format of its tool, `account.isyncrc` and
`notmuch.ini`, with a placeholder such as `@address@` for every value of an
account. The mailbox directory persists on a machine whose root is erased at every start. Every
session of the user names the configuration of notmuch and the directory of nmbug. Its interface
offers the mailbox directory, relative to the home.

Its interface offers the mailbox directory and the `announcement`, none beside a center of the
notifications. It supports the interface `linux` of the system and offers its realization in the
channel `home` of that interface.

It depends on the adapters of the secrets of its flavor, `flavors.(flavor).security.secrets`,
as a `required_map`, so a flavor without one is an error at the adapter, whether or not it
states a secret, and it reads the path of a secret from the publication of the adapter of the
secrets that claims it.
