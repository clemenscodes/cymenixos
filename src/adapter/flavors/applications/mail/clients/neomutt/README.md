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
newest first, and shows HTML through the mailcap.

The file of every account, `.config/neomutt/<address>`, reads its maildir below the mailbox
directory, submits through the program of the default synchronizer for its address, shows the
sidebar as its settings state and offers the inbox of notmuch as a virtual mailbox. NeoMutt itself
connects to no server, so neither file names a certificate or a mechanism of a login: the
synchronizer does.

NeoMutt writes mail, and `.config/neomutt/mailcap` opens text and subtitles, in the `editor_command`
its settings name, or else in `$EDITOR`, which the default editor of its user, the role
`flavors.(flavor).applications.text.editors`, sets in the session. A dependency of NeoMutt on the
editors would close a cycle, since the editors reach the keyring, the keyring the agent of the keys,
and the agent the desktop that receives the chord of NeoMutt. The mailcap opens HTML through
`xdg-open` in the program the associations of its user name for HTML, such as the default browser,
or as text in lynx, images in the command of the default image viewer of its user,
`flavors.(flavor).applications.images.viewer`, PDF in the command of the default viewer of
documents, `flavors.(flavor).applications.documents.viewer`, video and audio in the command of the
default player of media, `flavors.(flavor).applications.media.player`, and encrypted mail and keys
in GnuPG. A line whose role its user does not have is left out, so the client knows no viewer and no
player itself. HTML takes the way through the associations, and GnuPG is its own, because a browser
and the agent of the keys read the desktop that receives the chord of NeoMutt, so a dependency of
NeoMutt on the browsers or on `flavors.(flavor).applications.keys.agent` would close a cycle. Lynx
dumps HTML at the `width` of the `html` of its settings, or at its own width without one.

The `sidebar` of its settings states its `visibility`, hidden by default, and its `width`, 30
columns by default. The `confirmation` of the `deletion` states whether NeoMutt asks before it
deletes the messages marked for deletion, as it does by default, and the `interval` of the
`checking` states how often it looks for new mail, every five seconds by default. Each default is
the default of NeoMutt.

NeoMutt shows dates in the `date_format` its settings name, none by default. Without one, where
its user has a region, `flavors.(flavor).region`, with the exception `region` of the node of the
client laid over it, NeoMutt shows the date and the time of the `clock` of the region, the
locale's own date, `%x`, and its own time, `%X`, where the clock names no pattern and no cycle of
the hours, in the locale of the formats of time of the region. Without a format and a region,
NeoMutt keeps its own format of dates.

Its interface offers its application, `neomutt` in the `terminal_command` its settings name or in
the command of the default terminal of its user, with no desktop entry, and states it the `default`
where the `default_client` of its node names it.

The `chords` of its settings name the chord of its `launch`, none by default. With a chord, the
desktop of its user opens NeoMutt with it in the `terminal_command` its settings name, or else in
the command of the default terminal of its user, the role `flavors.(flavor).applications.terminal`,
and without a chord or a terminal the desktop binds no key for it.

NeoMutt names no color itself. Where its user has a theme of the appearance, with the exception of
the node of the client laid over it, the file `.config/neomutt/theme` turns on the colors of 24 bits
and gives the index, the pager, the sidebar, the headers, the quotes, the status, the headings,
lists and code in the body and the lines of GnuPG the colors of its palette, and `neomuttrc` reads
it last. Without a theme, NeoMutt shows its own colors.

The texts live in `foreign_code` in the format of NeoMutt: `neomuttrc`, `account.neomuttrc`, and
`registration.neomuttrc` and `inbox_macro.neomuttrc` for each account, with a placeholder such as
`@address@` for every value, `mailcap` with a placeholder for every program, and `theme.neomuttrc`
with a placeholder for every color of the palette, such as `@accent@`.
