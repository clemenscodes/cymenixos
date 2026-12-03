# Icons

The port `flavors.(flavor).appearance.icons`: the theme of icons every program of a flavor shows,
defined once. The adapter is the theme of icons, and the port has no settings. Its interface
offers the `name` by which a program looks the theme up, such as `Papirus-Dark`, and every toolkit
and the panel read that name, so no program names the theme of icons again.
