# Notifications

The port `flavors.(flavor).session.desktop.notifications`: the center that shows the notifications
of the session and keeps them until a person dismisses them. It reads the concerns of the
appearance where the flavor has them: the theme, `flavors.(flavor).appearance.theme`, and the font
of text, `flavors.(flavor).appearance.fonts.text`.

Its setting `appearance` is the exception of the appearance of `src/core/appearance`, which wins
over the theme and the font of the appearance of its user where it states a field.
