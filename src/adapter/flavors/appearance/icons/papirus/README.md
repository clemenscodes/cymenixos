# Papirus

The adapter `papirus` of the port `flavors.(flavor).appearance.icons`: the theme of icons Papirus
with the folders of Catppuccin, whose `name` and whose `package` its interface offers. It reads the
theme of its user through `core.concern`, with the exception `appearance.theme` of its node laid
over it: the mode of the theme picks `Papirus-Dark` or `Papirus-Light`, and a theme whose identity
is a variant and an accent of Catppuccin colors the folders by them. Without a theme, or where the
exception states the `presence` `absence`, it is `Papirus-Dark` with `macchiato` and `blue`
folders. Its setting `name`, none by default, names a theme of the package in place of the one the
mode picks. Its setting `package` is the package of the themes, `catppuccin-papirus-folders` by
default, and its setting `folders` states the color of the folders, the `flavor` of Catppuccin and
its `accent`, each none by default, so the theme decides them, with which the adapter builds the
package.

The theme is a link below `.icons` and `.local/share/icons` of the home of its user, where the
specification of icon themes looks for it, and the package and the icons of hicolor, which every
theme of Papirus inherits, are programs of its user, so a program finds the themes `Papirus`,
`Papirus-Dark` and `Papirus-Light` below the `share/icons` of the profile of its user as well.
