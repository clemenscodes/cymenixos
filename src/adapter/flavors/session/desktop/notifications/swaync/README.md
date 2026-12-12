# Swaync

The adapter `swaync` of the role `flavors.(flavor).session.desktop.notifications`: the notification
center of Sway in the programs of its user, with its files below `.config/swaync` in the home:
`config.json`, which places it and its notifications at the `position` of the node, lets each
notification disappear after the `expiry` of its urgency in whole seconds, since swaync counts
seconds alone and an expiry that is no whole second or under one is an error of the adapter,
shows it at the width of the `popup` and animates it for the `transition` of the node, and
`style.css`, its style in the
family and the size of the font of text of the appearance, `sans-serif` and the size of GTK where
the user has none, whose colors come from the palette of the theme of the appearance,
`foreign_code/palette.css` filled with it: the background of the center, the shadow behind every
notification and every action, the selection for every raised surface, the border for the frame of
every notification and of the center, the foreground and the subtext of the text, the accent for a
selected element, a title and a switch, the color of an error for the close button and that of a
success for the summary of a notification. The style names no color of its own. A user without a
theme receives the colors of `foreign_code/colors.css` instead, the grey colors of the style that
swaync ships. Every surface is rounded with the corner radius of the shape of the theme, and with
the radii of 5, 7 and 10 pixels of the style where the theme states none, and every element
animates for the `transition` of the node, the same duration as in `config.json`. The exception of
the appearance of the node is laid over the theme and the font before swaync reads them, and with
the `presence` of its theme stated as `absence` swaync keeps its own colors and radii. Nothing starts it: the
session bus starts it when a program sends a notification and no other center responds, through
the files of its services of the bus, which it places below `.local/share/dbus-1/services`, where
the session bus of its user looks for them, since the programs of a user are in no directory of
the bus.

Its settings state what only swaync knows, and every default is the default of swaync:

- `center`, the control center, with its `size`, a `width` of 500 and a `height` of 600 pixels by
  default, its `margin` at the `top`, the `bottom`, the `left` and the `right`, 0 pixels each by
  default, and its `widgets`, the names of the widgets of swaync in their order, `inhibitors`,
  `title`, `dnd` and `notifications` by default;
- `images.body`, the `width` and the `height` of the image in the body of a notification, 200 and
  100 pixels by default.

Where a panel of the desktop of its user states a service in its `notifications`, swaync is the
error `notification_service_collision`, since the panel already owns
`org.freedesktop.Notifications` and the session bus would otherwise start swaync for whichever
notification arrives before the panel takes the name.

Its interface offers `notify-send` of libnotify as the `sender` of a notification, which reaches
swaync through `org.freedesktop.Notifications`.

Its texts in the formats of their tools are in `foreign_code` beside this file: `colors.css`,
`config.json`, the configuration every setting is laid over, `palette.css`, `style.css`.
