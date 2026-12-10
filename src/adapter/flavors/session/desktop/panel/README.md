# Panel

The port `flavors.(flavor).session.desktop.panel`, an `Option` of a list of adapters: every panel
of the desktop, with its bars and their menus, side by side, which its node selects by name in
`adapter`, such as `adapter = [ "quickshell" ];`, with the settings of each under
`adapters.<name>`. An integrated panel, such as `quickshell`, brings the launcher of applications
and the notifications of the desktop as well, and its interface states it in
`notification_service`: `presence` where the panel owns `org.freedesktop.Notifications` on the
session bus of its user, `absence` where it does not. A user has exactly one service of the
notifications, so the port `flavors.(flavor).session.desktop.notifications` reads the interface of
every panel, and a center of the notifications beside a panel that serves them is an error of the
evaluation, never a race of the session bus over who takes the name first.

Every panel reads the actions of the login of its flavor, `flavors.(flavor).session.login`, where
the flavor has one, so the menu of power locks, logs out, suspends, hibernates, restarts and shuts
down through the programs of the login alone. It reads the theme, the icons and the monospace font
of the appearance of its user and the synchronization of the mail of its user,
`flavors.(flavor).applications.mail.synchronization`, each where the flavor has one, so a panel
shows the colors, the icons and the font of the person and counts the new mail in the directory of
its mailboxes. The setting `appearance` of the port is the exception of the appearance of
`core.appearance` for the panels alone.
