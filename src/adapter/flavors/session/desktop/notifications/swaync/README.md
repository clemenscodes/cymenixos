# Swaync

The adapter `swaync` of the role `flavors.(flavor).session.desktop.notifications`: the notification
center of Sway in the programs of its user, with its files below `.config/swaync` in the home:
`config.json`, which places it at the top right with the title, the players, the switch for
silence and the notifications, and `style.css`, its style in the family of the font of text of
the appearance, `sans-serif` where the user has none, whose colors come from the palette of the
theme of the appearance, `foreign_code/palette.css` filled with it: the background of the center, the shadow behind every notification,
the selection for every raised surface, the border, the foreground and the subtext of the
text and the accent for a selected element. A user without a theme receives the colors of
`foreign_code/colors.css` instead. The exception of the appearance of the node is laid over
the theme and the font before swaync reads them. Nothing starts it: the session bus starts it
when a program sends a notification and no other center responds.

Its texts in the formats of their tools are in `foreign_code` beside this file: `colors.css`,
`config.json`, `palette.css`, `style.css`.
