# NeoMutt

The adapter `neomutt` of the port `flavors.(flavor).applications.mail.clients`: NeoMutt in
the home of its user, with abook for the queries of addresses and lynx for mail in HTML, over every
account of the mail of its user, which it reads from the maildirs of the default synchronizer of the
mail and submits through its program. `.config/neomutt/neomuttrc` keeps the caches of headers and
messages below `.cache/neomutt`, binds the keys of vi to the index, the pager, the browser and the
sidebar, binds `i1`, `i2` and onward to the inbox of each account in the order of their names, and
`g`, `M` and `C` with `i`, `d`, `j`, `t`, `s` and `a` to changing to, moving to and copying to the
inbox, drafts, junk, trash, sent mail and archive. It registers the inbox of every account with a
hook that reads the file of the account, reads the file of the default account, sorts by date,
newest first, shows HTML through the mailcap and colors the index, the headers and the body.

The file of every account, `.config/neomutt/<address>`, reads its maildir below the mailbox
directory, submits through the program of the default synchronizer for its address, shows the
sidebar and offers the inbox of notmuch as a virtual mailbox. `.config/neomutt/mailcap` opens text
in `$EDITOR`, HTML, images and PDF in the command of the default viewer of documents of its user,
`flavors.(flavor).applications.documents.viewer`, or HTML as text in lynx, video and audio
in the command of the default player of media of its user,
`flavors.(flavor).applications.media.player`, and encrypted mail and keys in GnuPG. A line
whose role its user does not have is left out, so the client knows no viewer and no player itself.
On the desktop of its user, `SUPER` with `E` opens NeoMutt in the `terminal_command` its settings
name, or else in the command of the default terminal of its user, the role
`flavors.(flavor).applications.terminal`, and without either the desktop binds no key
for it.

Where its user has a theme of the appearance, with the exception of the node of the client laid
over it, the file `.config/neomutt/theme` turns on the colors of 24 bits and gives the index, the
pager, the sidebar, the headers, the quotes and the status the colors of its palette, and
`neomuttrc` reads it last, so its colors take the place of the fixed ones before it.

The texts live in `foreign_code` in the format of NeoMutt: `neomuttrc`, `account.neomuttrc`, and
`registration.neomuttrc` and `inbox_macro.neomuttrc` for each account, with a placeholder such as
`@address@` for every value, `mailcap` with a placeholder for every program, and `theme.neomuttrc`
with a placeholder for every color of the palette, such as `@accent@`.
