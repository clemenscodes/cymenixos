# Hyprlock

The adapter `hyprlock` of the role `flavors.(flavor).session.desktop.lock.screen`: hyprlock, and
its program `lock-screen`, `foreign_code/lock.sh`, which its interface offers as the command that
locks the session. Its configuration, `foreign_code/hyprlock.conf`, is the layout of the theme of hyprlock of
Catppuccin, which the earlier NixOS of the owner had through the module of Catppuccin: it locks at
once without a bar of progress and hides the cursor, shows the layout of the keyboard at the top
left, the time and the date at the top right, the picture of the setting `avatar` in the middle,
framed in the accent, where the person states one, and below it the field for the password, which
names the person and a failed attempt, over a wallpaper on the background. Its colors come from
the palette of the theme of the appearance, with the exception of the appearance of the node laid
over it: the background, the foreground for the text, the accent, the selection inside the field,
and the states `error` and `warning` for a failed attempt and Caps Lock, or the colors of
Catppuccin Macchiato where the user has no theme. At every lock, `lock-screen` takes a wallpaper at
random from the directory `wallpapers` of the directories of the person, where the person has
one, writes the configuration with it into the runtime directory of its user and starts hyprlock
with it.

hyprlock unlocks through the service `hyprlock` of the stack of authentication of its flavor,
`flavors.(flavor).security.authentication.stack`, which it contributes for its user. The service
opens no session, so the participants of a session stay out of it, and every user contributes the
same service, which the stack writes once.

Its texts in the formats of their tools are in `foreign_code` beside this file: `hyprlock.conf`
and `lock.sh`.
