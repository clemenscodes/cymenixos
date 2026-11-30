# Panel

The port `flavors.(flavor).session.desktop.panel`: the panel of the desktop, with its bars and
their menus. An integrated panel, such as `quickshell`, brings the launcher of applications and
the notifications of the desktop as well.

It reads the theme and the monospace font of the appearance of its user and the synchronization
of the mail of its user, `flavors.(flavor).applications.mail.synchronization`, each where the
flavor has one, so a panel shows the colors and the font of the person and counts the new mail in
the directory of its mailboxes. Its setting `appearance` is the exception of the appearance of
`core.appearance` for the panel alone.
