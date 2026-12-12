# Hypridle

The adapter `hypridle` of the role `flavors.(flavor).session.desktop.lock.idle`: hypridle, which
runs once, as the service `hypridle` of the graphical session of its user, and never as a start
command of the desktop. `.config/hypr/hypridle.conf` in the home of its user locks through the
command of the lock screen when the login requests a lock, and through the action `lock` of the
login before every sleep where the node states its `sleep.lock`. Every stage the node states is a
listener of hypridle, in the order dimming, lock, display and suspension, each warning a listener
before its stage that sends its message through the sender of a notification of the notifications
of its flavor, or of a panel that serves the notifications where the flavor has no notifications.
The dimming lowers the brightness through brightnessctl and restores it at the next input, the
display switches off and on through the `deactivation` and the `activation` of the `power` of the
`display` of the interface of the desktop, and the suspension runs a program that suspends unless
a player plays where the node states the `playback_exception`, and the action `suspension` of the
login otherwise.

It locks and suspends through the actions `lock` and `suspension` of the interface of
`flavors.(flavor).session.login` alone, and never through a tool of the login, so a login without
actions is an error of this adapter. A warning without a sender of a notification and a display
stage without a desktop that states the power of its displays are errors of the adapter as well.
hypridle counts whole seconds, so a delay under one second or one that is no whole second is an
error of the adapter too. hyprlang reads a hash as the start of a comment, so the adapter doubles
every hash of a message.

Its setting `inhibitors` states whether hypridle respects the requests of programs that keep the
session awake, through the session bus, the login and Wayland: `respect`, the default of hypridle,
or `disregard`.

Its text in the format of its tool is in `foreign_code` beside this file: `hypridle.conf`.
