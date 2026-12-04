# Hyprlock

The adapter `hyprlock` of the role `flavors.(flavor).session.desktop.lock.screen`: hyprlock, and
its program `lock-screen`, `foreign_code/lock.sh`, which its interface offers as the command that
locks the session. Its configuration, `foreign_code/hyprlock.conf`, locks at once without a bar of
progress, hides the cursor, shows the time above a field for the password, which names a failed
attempt, so a locked screen always shows that it waits for the password, and shows a wallpaper on
the background color of the palette of the theme of the appearance, with the exception of the appearance of the node laid over it, or on
black where the user has no theme. At every lock, `lock-screen` takes a wallpaper at random from
the directory `wallpapers` of the directories of the person, where the person has one, writes the
configuration with it into the runtime directory of its user and starts hyprlock with it.

hyprlock unlocks through the service `hyprlock` of the stack of authentication of its flavor,
`flavors.(flavor).security.authentication.stack`, which it contributes for its user. The service
opens no session, so the participants of a session stay out of it, and every user contributes the
same service, which the stack writes once.

Its texts in the formats of their tools are in `foreign_code` beside this file: `hyprlock.conf`
and `lock.sh`.
