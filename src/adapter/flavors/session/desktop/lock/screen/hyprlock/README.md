# Hyprlock

The adapter `hyprlock` of the role `flavors.(flavor).session.desktop.lock.screen`: hyprlock, and
its program `lock-screen`, `foreign_code/lock.sh`, which its interface offers as the command that
locks the session. Its configuration, `foreign_code/hyprlock.conf`, follows the layout of the theme
of hyprlock of Catppuccin: the layout of the keyboard at the top left, the time and below it the
date at the top right, each where the node states it, the picture of the setting `avatar` in the
middle, framed in the accent, where the account states one, and below it the field for the
password, which names a failed attempt, over the background. Every label and the field write in
the family of the font of text of the appearance, `Sans` where the user has none, and every label
in the size the node states for it, or the size of that font, 16 where the user has none. The time
follows the time pattern of the clock of the region through `date` every second where the region
states one, and otherwise shows a clock of 12 hours where the clock of the region states the
`twelve_hour_cycle`, and of 24 hours otherwise. The date refreshes every minute through `date` of coreutils, in the format the
node states, or the date pattern of the clock of the region, or `%x`, the date of the locale, and
with the locale of the time of the region as its `LC_TIME` where the user has a region. The
exception of the region of the node is laid over the region, and as `null` hyprlock
reads no region. Its colors come from the palette of the theme of the
appearance, with the exception of the appearance of the node laid over it: the background, the
foreground for the text, the accent, the selection inside the field, and the states `error` and
`warning` for a failed attempt and Caps Lock. Where the user has no theme, it shows black, white
and grey, and for a failed attempt and Caps Lock the red and the orange of hyprlock itself, so it
borrows no color of a theme. At every lock, `lock-screen` takes the wallpaper where the node states
`random_wallpaper`, from the directory `wallpapers` of the directories of the account,
`flavors.(flavor).applications.files.directories`, which the adapter reads as a dependency of its
own where the flavor has them, writes the configuration with it into the runtime directory of its user and
starts hyprlock with it and the `grace` of the node in whole seconds. hyprlock counts the grace in
seconds alone, so a grace that is no whole second is an error of the adapter. hyprlang reads a hash
as the start of a comment, so the adapter doubles every hash of the placeholder and the date
format.

Its settings state what only hyprlock knows, and every default is the default of hyprlock:

- `avatar`, absent by default, with its `path` and its `size` in pixels, 150 by default;
- `background.blur.passes`, 0 by default;
- `input_field`, with its `size`, a `width` of 400 and a `height` of 90 pixels by default, the
  `thickness` of its `outline`, 4 pixels by default, the `size` and the `spacing` of its `dots` in
  percent of its height, 25 and 20 by default, its `fade`, a boolean, `true` by default, which fades
  the empty field, and its `attempt_count`, a boolean, `false` by default, which as `true` follows a failed attempt with
  the count of failed attempts.

hyprlock unlocks through the service `hyprlock` of the stack of authentication of its flavor,
`flavors.(flavor).security.authentication.stack`, which it offers for its user as its realization
in the channel `authentication` of the interface linux. The service opens no session, so the
participants of a session stay out of it, and every user offers the same service, which the stack
writes once. Its programs are its realization in the channel `home`.

hyprlock and `lock-screen` are programs of its user, never of the root below `/usr/bin`: the
idle daemon, the lid and the bindings of the desktop lock through the `command` of its interface,
a path in the store, and nothing that runs as root starts a lock by its name. elogind only signals
a lock to the session, whose idle daemon runs that command.

Its texts in the formats of their tools are in `foreign_code` beside this file: `hyprlock.conf`
and `lock.sh`.
