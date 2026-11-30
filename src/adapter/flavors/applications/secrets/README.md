# Secrets

The port `flavors.(flavor).applications.secrets`, an `Option` and a role of a person: the secrets
of a person, such as the password of a mail account or the token of a service. The node of a
flavor states the secrets of every user, and `preferences.(user).applications.secrets` those of one
user. Its setting `names` states every secret the person decrypts, by its name, and a name with
slashes, such as `mail/password`, names a nested secret. An adapter decrypts every secret while the
machine runs, with the rights of the person alone, into a file only the person reads, so no secret
ever enters the store. Its interface offers `directory`, the directory of the decrypted files,
relative to the home, which another role reads to find a secret by its name.

The secrets of the machine and of the services it runs are the port
`flavors.(flavor).security.secrets`.
