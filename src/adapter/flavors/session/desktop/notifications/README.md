# Notifications

The port `flavors.(flavor).session.desktop.notifications`: the center that shows the notifications
of the session and retains them until an account dismisses them. It reads the concerns of the
appearance where the flavor has them: the theme, `flavors.(flavor).appearance.theme`, and the font
of text, `flavors.(flavor).appearance.fonts.text`. It reads no panel: a user has exactly one
service of the notifications, and every panel of the desktop,
`flavors.(flavor).session.desktop.panel`, reads this port, so a panel that states a service in its
`notifications` beside a center of this port is the error `notification_service_collision` at the
panel, and the user states no center of the notifications beside such a panel.

Its interface is the `notification_service` of `src/core/desktop`: the `sender`, the program that
sends a notification with a summary and an optional body to the running center, so a role that
notifies, such as the idle timer or the synchronization of the mail, sends through the center of
its user and never through a program it chose itself. A role that notifies reads this port and the
`notifications` of every panel, since either may serve the notifications of its user.

Its settings are the `notifications` of `src/core/desktop`, which a panel that serves the
notifications states alike, and state how every notification shows, each by default as the
notification center of Sway shows it:

- `position`, its `horizontal_alignment`, `left`, `center` or `right`, `right` by default, and its
  `vertical_alignment`, `top`, `center` or `bottom`, `top` by default;
- `expiry`, the duration, `{ milliseconds; }`, after which a notification of each urgency
  disappears, `low_urgency` after 5 and `normal_urgency` after 10 seconds, and `critical_urgency` never, since a
  notification whose expiry is `null` stays until an account dismisses it;
- `popup.width`, the width of a notification in pixels, 500 by default;
- `transition`, the duration of its animation, 200 milliseconds by default.

Its setting `appearance` is the exception of the appearance of `src/core/appearance`, which wins
over the theme and the font of the appearance of its user where it states a field.
