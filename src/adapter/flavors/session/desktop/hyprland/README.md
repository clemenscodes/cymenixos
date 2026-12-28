# Hyprland

The adapter `hyprland` of the role `flavors.(flavor).session.desktop`: the configuration of
the session of Hyprland of its user, `.config/hypr/hyprland.lua`, and the configuration of
its language server, `.config/hypr/.luarc.json`, in the home of the user. The flavor provides
Hyprland itself; its setting `package` names the package whose `hyprctl` the session calls. The
programs of its user receive awww, at-spi2-core, whose
service `org.a11y.Bus` the session bus of the user starts on demand from the programs of the user,
so a program of GTK, such as the prompter of gcr, finds the bus of accessibility instead of warning
that it is missing, and every program of its setting `programs`, none by default, such as
brightnessctl or wl-clipboard.

The configuration states the input with the `layout`, the `variant` and the `options` of the
keyboard of its user, the concern `flavors.(flavor).input.keyboard`, and the acceleration and the
scrolling of its pointer, `flavors.(flavor).input.pointer`, each with the exception of the `input`
of the node laid over it, and none where that exception is `null`; the
rules of its `monitors`,
and the variables a session of Wayland names. Every value of the port that is not none reaches the
configuration: the `arrangement` of the `layout` as the layout `master` or `dwindle`, its `gaps`,
the `size` of the `border` and the `rounding` of the `decoration`, whether the focus follows the
`pointer`, and the `wake_events` of the display. Its own settings state what Hyprland alone knows,
each none by default, which leaves the value of Hyprland, every switch a boolean: the `blur` of its
`decoration` with its `visibility`, its `passes`, its `size`, its `noise`, its `contrast`, its `brightness`, the `level` and
the `darkness` of its `vibrancy`, and whether it blurs the `special_workspaces`; the `logo` and the
`splash` of its `branding`; the `news` of its `ecosystem`; the `cycling` of its `workspaces`, so a
workspace remembers the workspace before it; and its `swallowing`, none by default, whose windows hide while a
window they start is open: stated, even as `{ }`, it swallows the windows of the class of the
window of the default terminal of its user, `flavors.(flavor).applications.terminal`, which it finds
among the `terminals` of the channel `desktop` by the command of that terminal, and its
`class`, a regular expression, such as `^(kitty)$`, wins over that class, so a swallowing without a
class and without a terminal that names the class of its window is an error. A swallowing of
`null`, the default, swallows nothing.

Where the user has a theme, with the exception of the appearance of the node laid over it,
`foreign_code/colors.lua`, filled with its palette, colors the border of the active window with its
accent and its highlight, a gradient that turns by the `angle` of the `gradient` of the `border` of
its `decoration`, 0 by default, and that of every other window with its border, the shadow of the
windows with its shadow, the background behind every window with its background, the border of a
group like that of a window, with its highlight for a locked group, and the bar of a group with its
accent, its border and its foreground for its text; a color of eight digits, such as `#33ccffee`
in an exception of the node, retains its last two as its opacity. Where the user has a text font,
`flavors.(flavor).appearance.fonts.text`, with the same exception laid over it, its family is the
font of Hyprland and of the bar of a group, and its size the size of that bar. Where
the user has a cursor, with the same exception laid over it, Hyprland sets it with
`hyprctl setcursor` at its start, by its name and its size; the variables of the cursor belong to
the cursor alone. Once Hyprland has started, the session runs the program at the path of the
platform, `cymenixos.linux.paths.graphical_session_program`, which the root owns and which
hands the variables of the session to the bus and starts the session services of the user where
the flavor has account services, so the desktop names no other adapter. At its start, it also
starts `awww-daemon` and shows a random wallpaper from the directory `wallpapers` of the
directories of the user and from the `collection` of the `wallpapers` of the port, then every start
command its roles offer, and then every start command of the node. Where the `wallpapers`
state a `rotation`, the program `wallpaper` shows the next random wallpaper after every `interval`
instead. The choice picks only images, by the extension of their names, waits up to ten seconds for
`awww-daemon` and tries the next image where `awww` cannot show one, and the rotation goes on after
its interval where it showed none.

It states every window rule its roles offer and then every rule of the `window_rules` of the
node, each with its `class`, its `arrangement`, `tiled_window` or `floating_window`, its
`centering`, a boolean, and its `opacity`, every chord of the `chords`
of the port with the action of Hyprland it names,
the submap `passthru` for the `passthrough`, the special workspace `magic` for the `scratchpad`,
and the steps of the `increment` of the `resizing` of the `window` for every chord of the resizing,
since a chord of the resizing without an increment is an error. Then come every key binding its roles
offer and the node states. Two of those bindings or chords of one chord, whatever the order
of their modifiers, are an error, since Hyprland would run both. Where the node names the display
of the `lid`, closing the lid while that display is the only one locks the session through the
command of the lock screen, or switches the display off where the user has no lock screen, and
closing it beside further displays disables the display of the lid. Opening the lid brings that
display back in the `restoration` of its `lid`, a publication with its `mode`, its `position` and
its `scale`, or, by default, in its preferred mode at an automatic position.

Every rule of the `rules` of its `monitors` comes before the `fallback`, a publication for every other
output, none by default, which leaves the rule of Hyprland: the `output`, a name such as `DP-1` or a
description such as `desc:ASUSTek COMPUTER INC PG32UCDP`, its `mode`, by default `preferred`, the
mode the monitor prefers, its `position`, by default `auto`, its `scale`, by default 1, and its
`high_range`, where the monitor shows HDR: its `bit_depth`, by default 10, the transfer of the
content of standard range, `standard_transfer`, by default `gamma22`, its
`standard_minimal_luminance` and `standard_maximal_luminance` in nits and its `standard_saturation`,
by default 1.0. Where a monitor shows HDR, the rendering retains an unmodified copy of every frame,
scans no surface out directly, leaves the automatic HDR of a fullscreen window off and forces the
transfer `gamma22` on content of standard range, so a window of standard range retains its colours on
that monitor.

It writes no preference of the portals: the `preferences` of `flavors.(flavor).display.portals`
decide which backend serves which interface, so no file in the home outranks them.

Its texts in the formats of their tools are in `foreign_code` beside this file:
`colors.lua`, `hyprland.lua`.

Its interface names the program `Hyprland` of its package as the command of its application that
starts the session, `wayland` as the protocol of its display, and the commands of `hyprctl` that switch every
display off and on, the `deactivation` and the `activation` of the `power` of its `display`, whose
deactivation the lid also runs where the user has no lock screen. Its interface names no control
protocol, since no port knows one: Hyprland serves `hyprland_socket`, the sockets of Hyprland, and
it refuses through `control_protocol_errors` of the desktop structures of the platform Linux,
`cymenixos.linux.structures.desktop`, every other control protocol its roles offer as a
requirement.

It offers `hyprland.desktop`, the session file the package ships, as the desktop entry of that
command in the channel `applications` of the interface linux.

It offers its programs and files as its realization in the channel `home` of the interface linux,
and states to the authorization of its flavor, in the channel `authorization`, that its account
needs `graphics.use`, with the key of the desktop as its role, so a flavor whose authorization does not grant it to the user is a grant
absence at the grants of that user in the authorization, which names the user, the desktop and the
grant.

Its log, `hyprland.log` below the directory of its instance, states the time of every line, so the
start of a session shows where it spends its time.

It reads the directories of the account, `flavors.(flavor).applications.files.directories`, as an
optional dependency of its own, for the directory `wallpapers`: an account without them has no
wallpaper, so Hyprland starts neither `awww-daemon` nor a wallpaper, installs neither, and binds
no chord of the wallpaper.

It reads every key binding, start command, window rule and control protocol that the selected
adapters, its roles among them, offer in the channel `desktop` of the interface `linux`.

For the check of a machine, its home offers in its `probes` the probe `session`, which passes while
Hyprland runs for the account and which every other probe awaits as its `readiness`, the probe
`terminal`, which starts the command of the default terminal of the account for two seconds in the
environment of the session, where the account has one, and the probe `wallpaper`, which passes
where awww shows an image, where the account has directories.
Every probe receives as its argument the pattern of the process of Hyprland, which matches
`Hyprland` and `.Hyprland-wrapp`, the name the kernel gives the program the wrapper of nixpkgs
starts, cut to 15 characters.
