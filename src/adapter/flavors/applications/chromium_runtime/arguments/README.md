# The arguments of Chromium

The part `arguments` of the family `chromium_runtime`: the command line of a program built on
Chromium, a browser of the family of Chromium or an application of Electron, for the desktop of its
user. It receives the interface of the desktop, or
none, the `arguments` of the program, and the features it turns on, `activations`, and off,
`deactivations`.

On a desktop whose `display_protocol` is `wayland`, the program runs on the platform `wayland` of
Ozone with the input methods of Wayland and turns on `WaylandWindowDecorations`, so it draws its own
frame and never runs through XWayland. On `x11` it runs on the platform `x11`, and without a desktop
it receives no argument of a display. Since Chromium retains only the last of several switches of one
kind, every feature of the program and of its display is named in exactly one `--enable-features`,
and every feature it turns off in exactly one `--disable-features`. A feature of the display that
the program names among the features it turns off, such as `WaylandWindowDecorations`, leaves the
switch that turns features on, so the program decides.
