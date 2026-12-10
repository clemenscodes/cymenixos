# Notifications

The port `flavors.(flavor).session.desktop.notifications`: the center that shows the notifications
of the session and keeps them until a person dismisses them. It reads the concerns of the
appearance where the flavor has them: the theme, `flavors.(flavor).appearance.theme`, and the font
of text, `flavors.(flavor).appearance.fonts.text`. It reads every panel of the desktop,
`flavors.(flavor).session.desktop.panel`, as well: a user has exactly one service of the
notifications, so where one of those panels states the `presence` of its `notification_service`,
every adapter of this port is the error `notification_service_collision` at its adapter, and the
user states no center of the notifications beside such a panel.

Its setting `appearance` is the exception of the appearance of `src/core/appearance`, which wins
over the theme and the font of the appearance of its user where it states a field.
