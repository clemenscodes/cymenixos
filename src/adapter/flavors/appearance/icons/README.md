# Icons

The port `flavors.(flavor).appearance.icons`: the theme of icons every program of a flavor shows,
defined once. The adapter is the theme of icons. It reads the theme of its user where the flavor
states one, so an adapter picks the variant of its icons by the mode and the accent of the theme,
and its setting `appearance` is the exception of the appearance of `core.appearance`, which an
adapter lays over the theme through `core.concern`. Its interface offers the `name` by which a
program looks the theme up, such as `Papirus-Dark`, and the `package` that contains its files;
every toolkit and the panel read that name, so no program names the theme of icons again, and a
program outside the home of a user, such as a greeter, installs the package itself.
