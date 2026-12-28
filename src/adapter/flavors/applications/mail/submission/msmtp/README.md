# Msmtp

The adapter `msmtp` of the port `flavors.(flavor).applications.mail.submission`: msmtp of its
`package`, `msmtp` by default, which submits the mail of every account of the mail of its user to
the server of the submission of that account. `.config/msmtp/config` names one account of msmtp for
every account of the mail, by its address, and the default account of the accounts as its default.
It submits over TLS, with `tls_starttls` on for a server of STARTTLS, and verifies the certificate
of the server against the certificates of the machine. The mechanism of the authentication at the
server is `auth` of msmtp, `login` or `plain`, and without one msmtp picks one itself, `on`. It
offers the `password` of the login of every account as the secret `mail/(account)/password` of
the account in `secrets` of its home, and the password is the output of `cat` of coreutils over the
path where the adapter of the secrets that claims it writes it, below the directory of the account.

Every session of the user names the queue of msmtp in `MSMTPQ_Q` and its log in `MSMTPQ_LOG`, below
`.local/share/msmtp` of the home. Its interface offers `msmtp` of its package as the `program` that
submits, which takes the account to send from after `-a`, and states in `default_selection` that it is the default where the
`default_submitter` of its node names it.

The text of every account lives in `foreign_code/account.msmtprc` in the format of msmtp, with a
placeholder such as `@address@` for every value of an account.

It supports the interface `linux` of the system and offers its realization in the channel `home` of
that interface.

It depends on the adapters of the secrets of its flavor, `flavors.(flavor).security.secrets`,
as a `required_map`, so a flavor without one is an error at the adapter, whether or not it
states a secret, and it reads the path of a secret from the publication of the adapter of the
secrets that claims it.
