# Grim

The adapter `grim` of the role `flavors.(flavor).session.desktop.capture.screenshots`: grim and
slurp with two programs of its user. `screenshot` takes an area an account selects with slurp, and
`fullscreenshot` takes every display. Where the flavor has a theme, slurp draws the frame of the
selection in the `border` of its palette and dims the rest of the screen with its `overlay`, and
the `appearance` of the port can change both colours or decline the theme. Without a theme slurp
retains its own colours. Both save the picture in the directory `screenshots` of the
directories of the user, named by the `file` of the port, or the way grim names it by itself,
such as `20261212_14h05m09s_grim.png`, and copy it to the clipboard through wl-clipboard where
the `clipboard` of the port says so. The `chords` of the port become key bindings it offers
to the desktop of the same user, so without a chord neither program is bound to a key. Its key
bindings reach the desktop through its interface, `key_bindings`, and it offers its programs as its
realization in the channel `home` of the interface linux.

Its settings are the `package` of grim, the `package` of its `selection`, slurp by default, and
the `width` of the `border` that it trims from every edge of an area, in pixels, `0` by default,
which retains the area whole. A width above it passes the area through ImageMagick first.

It requires the directories of the account, `flavors.(flavor).applications.files.directories`, as a
dependency of its own, since the port leaves them optional; a flavor that chooses it without them
is an error of the evaluation.
