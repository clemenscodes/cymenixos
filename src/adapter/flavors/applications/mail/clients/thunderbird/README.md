# Thunderbird

The adapter `thunderbird` of the port `flavors.(flavor).applications.mail.clients`:
Thunderbird in the home of its user, with one profile of its own, named by its `profile_name`,
which `.thunderbird/profiles.ini` makes the default. The file `user.js` of the profile states every
account of the mail of its user as an account of IMAP with its server of SMTP and its identity,
each server over TLS from its first byte where its encryption is `implicit_tls` and through
STARTTLS where it is `starttls`, with the normal password of Thunderbird for every mechanism of the
login. The default account of the accounts is the default for both, and the local folders follow
the accounts under `account1`, the key Thunderbird gives them when it makes them in a profile whose
accounts are named by their address, so `user.js` retains them in the list instead of dropping them
at every start. It uses the OpenPGP of its own instead of GnuPG, and the `default_client` of its
`checks` states whether it requests at its start to become the default client of mail, as
Thunderbird does by default. Thunderbird names every account, server and identity by the SHA-256
of the address, as Home Manager does, so an existing profile retains its folders. It synchronizes the
mail itself and needs no synchronization of the mail.

The `chords` of its settings name the chord of its `launching`, none by default, which opens
Thunderbird on the desktop of its user. The mode of the theme of the appearance of its user, with
the exception of the node of the client laid over it, makes the messages and the toolbar dark or
light in `user.js`. The fonts of text and of code of its user,
`flavors.(flavor).appearance.fonts.text` and `flavors.(flavor).appearance.fonts.monospace`, which
Thunderbird reads itself where the flavor has them, with the exceptions of the node laid over them, name the family of the default sans-serif font, which Thunderbird then shows by default,
and of its monospace font in `user.js`, each at its size converted from points to the pixels
Thunderbird counts, so the default of 12 points is the 16 pixels of Thunderbird. The region of its
user, with the exception `region` of the node laid over it, requests the language of its tag and
the formats of the locale of the system. A concern the flavor leaves out, or that the exception
declines as `null`, states nothing, so Thunderbird retains its own fonts and language.

Its interface offers its application, `thunderbird` with `thunderbird.desktop`, which opens links
of `mailto` and messages, and states in `default_selection` that it is the default where the `default_client` of its node names
it. `.thunderbird` persists on a machine whose root is erased at every start, and
`foreign_code/profiles.ini` is the text of its list of profiles.

It supports the interface `linux` of the system and offers its realization in the channels `applications`
and `home` of that interface, its desktop entry, `thunderbird.desktop`, in the channel
`applications`, beside its command. Its key bindings reach the desktop through its interface,
`key_bindings`.
