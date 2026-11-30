# Thunderbird

The adapter `thunderbird` of the port `flavors.(flavor).applications.mail.clients.(client)`:
Thunderbird in the home of its user, with one profile of its own, named by its `profile_name`,
which `.thunderbird/profiles.ini` makes the default. The file `user.js` of the profile states every
account of the mail of its user as an account of IMAP over TLS with its server of SMTP over TLS and
its identity, the default account of the accounts as the default for both, the local folders after
them, and two preferences: it never requests to become the default client of mail, and it uses the
OpenPGP of its own instead of GnuPG. Thunderbird names every account, server and identity by the
SHA-256 of the address, as Home Manager does, so an existing profile keeps its folders. It
synchronizes the mail itself and needs no synchronization of the mail. On the desktop of its user,
`SUPER` with `SHIFT` and `E` opens Thunderbird. The mode of the theme of the appearance of its user,
with the exception of the node of the client laid over it, makes the messages and the toolbar dark
or light in `user.js`. `.thunderbird` persists on a machine whose root is
erased at every start, and `foreign_code/profiles.ini` is the text of its list of profiles.
