# Screen

The port `flavors.(flavor).session.desktop.lock.screen`: the screen that locks the session of a
person until it authenticates again. Its interface offers the `command` that locks it, which the
desktop and the idle timer run. It reads the theme of the appearance,
`flavors.(flavor).appearance.theme`, and the directories of the person,
`flavors.(flavor).applications.files.directories`, such as the directory of its wallpapers, each
where the flavor has one.

Its setting `appearance` is the exception of the appearance of `src/core/appearance`, which wins
over the theme of the appearance of its user where it states a field.
