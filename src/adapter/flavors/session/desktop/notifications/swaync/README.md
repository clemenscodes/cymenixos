# Swaync

The adapter `swaync` of the role `flavors.(flavor).session.desktop.notifications`: the notification
center of Sway in the programs of its user, with its files below `.config/swaync` in the home:
`config.json`, which places it at the top right with the title, the players, the switch for
silence and the notifications, and `style.css`, its style in the family and the size of the font
of text of the appearance, `sans-serif` and the size of GTK where the user has none, whose colors
come from the palette of the theme of the appearance, `foreign_code/palette.css` filled with it:
the background of the center, the shadow behind every notification and every action, the selection
for every raised surface, the border for the frame of every notification and of the center, the
foreground and the subtext of the text, the accent for a selected element, a title and a switch,
the color of an error for the close button and that of a success for the summary of a
notification. The style names no color of its own. A user without a theme receives the colors of
`foreign_code/colors.css` instead. The exception of the appearance of the node is laid over
the theme and the font before swaync reads them. Nothing starts it: the session bus starts it
when a program sends a notification and no other center responds, through the files of its
services of the bus, which it places below `.local/share/dbus-1/services`, where the session bus of
its user looks for them, since the programs of a user are in no directory of the bus.

Where the panel of the desktop of its user states the `presence` of its `notification_service`,
swaync is the error `notification_service_collision`, since the panel already owns
`org.freedesktop.Notifications` and the session bus would otherwise start swaync for whichever
notification arrives before the panel takes the name.

Its texts in the formats of their tools are in `foreign_code` beside this file: `colors.css`,
`config.json`, `palette.css`, `style.css`.
