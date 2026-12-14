# Toolkits

The port `flavors.(flavor).appearance.toolkits.(toolkit)`: every toolkit of graphical programs,
such as GTK and Qt, each an entry with its adapter, which brings the theme, the cursor, the icons
and the fonts of the appearance to every program built with it. A program of a toolkit follows the
appearance through the adapter of its toolkit, so no program states the appearance again.

It reads the theme, the icons, the font of text and the monospaced font of the appearance of its
user and
the desktop of its user, `flavors.(flavor).session.desktop`, each where the flavor has one: the
desktop states the protocol of its display, which a toolkit prefers for its programs. A toolkit
that themes the cursor, such as `gtk`, reads the cursor of the appearance,
`flavors.(flavor).appearance.cursor`, itself. Its setting `appearance` is
the exception of the appearance of `core.appearance` for one toolkit, which every adapter lays
over what it reads through `core.concern`.
