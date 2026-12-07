# Hyprland

The adapter `hyprland` of the role `flavors.(flavor).session.desktop`: the configuration of
the session of Hyprland of its user, `.config/hypr/hyprland.lua`, and the configuration of
its language server, `.config/hypr/.luarc.json`, in the home of the user. The flavor provides
Hyprland itself; its setting `package` names the package whose `hyprctl` the session calls. The
programs of its user receive brightnessctl, hyprsunset, the night light of Hyprland, awww,
wl-clipboard and at-spi2-core, whose service `org.a11y.Bus` the session bus of the user starts on
demand from the programs of the user, so a program of GTK, such as the prompter of gcr, finds the
bus of accessibility instead of warning that it is missing.

The configuration states the input with the `layout`, the `variant` and the `options` of the
keyboard of its user, the concern `flavors.(flavor).input.keyboard`, the gaps, borders, blur and
master layout of cymenix, a rule for every display, and the variables a session of Wayland names.
Where the user has a theme, with the exception of the appearance of the node laid over it,
`foreign_code/colors.lua`, filled with its palette, colors the border of the active window with its
accent and its highlight and that of every other window with its border; a color of eight
digits, such as `#33ccffee` in an exception of the node, keeps its last two as its opacity. Where
the user has a
cursor, with the same exception laid over it, Hyprland sets it with `hyprctl setcursor` at its
start, by its name and its size; the variables of the cursor belong to the cursor alone. A key or a movement of the mouse wakes the display. Once Hyprland
has started, the session runs the program at the path of the platform,
`cymenixos.linux.paths.graphical_session_program`, which the hierarchy owns and which hands the variables
of the session to the bus and starts the session services of the user where the flavor has account
services, so the desktop names no other adapter. At its start, it also starts `awww-daemon` and the
rotation of the wallpapers, which shows a random wallpaper every
hour from the directory `wallpapers` of the directories of the user and from the collection of
the `wallpapers` of the port, then every start command
its roles contribute, and then every start command of the node.

It states every rule of its `window_rules`, each with its `class`, its `arrangement`,
`tiled_window` or `floating_window`, its `position`, `free_position` or `centered_position`,
and its `opacity`, the submap `passthru`, the key bindings of cymenix for windows, workspaces,
focus and the special workspace `magic`, `SUPER + W` for the program `BROWSER` names, and
every key binding its roles contribute and the node states. Where the node names the display of
the `lid`, closing the lid while that display is the only one locks the session through the
command of the lock screen, or switches the display off where the user has no lock screen, and
closing it beside further displays disables the display of the lid. Opening the lid brings that
display back in its native mode.

The files `.config/xdg-desktop-portal/hyprland-portals.conf` and `portals.conf` prefer the
portal of Hyprland and then that of GTK in this session, and that of GTK for choosing files
and opening addresses.

Its texts in the formats of their tools are in `foreign_code` beside this file:
`colors.lua`, `hyprland-portals.conf`, `hyprland.lua`, `portals.conf`.

Its interface names the program `Hyprland` of its package as the command of its application that
starts the session and `hyprland.desktop` as its desktop entry, the session file the package
ships, and `wayland` as the protocol of its display.

It states to the authorization of its flavor that its account needs `graphics.use`, with the key of
the desktop as its role, so a flavor whose authorization does not grant it to the user is a grant
absence at the grants of that user in the authorization, which names the user, the desktop and the
grant.

Its log, `hyprland.log` below the directory of its instance, states the time of every line, so the
start of a session shows where it spends its time.
