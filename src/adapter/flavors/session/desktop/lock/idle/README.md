# Idle

The port `flavors.(flavor).session.desktop.lock.idle`: the timer that dims, locks, switches off the
display and suspends the session once nobody uses it. Its `stages` state each step apart, and each
is absent until an account states it, so the timer does nothing by default:

- `dimming`, after its `delay`, lowers the brightness of the backlight by its `reduction` in percent
  until the next input;
- `lock`, after its `delay`, locks the session;
- `display`, after its `delay`, switches the display off until the next input;
- `suspension`, after its `delay`, suspends the machine, and with the `playback_exception`, a boolean,
  stated as `true` it skips the suspension while a player plays, `false` by default.

Every `delay` is a duration, `{ milliseconds; }`, of time without input. The dimming and the lock
take a `warning` beside it, absent by default, a notification with its `message` after its own
`delay`. Its `sleep` states with its `lock`, a boolean, whether the session locks before every sleep,
`false` by default.

It depends on `flavors.(flavor).session.login`, through whose actions it locks the session and
suspends the machine, and never through a tool of the login, and on the lock screen,
`flavors.(flavor).session.desktop.lock.screen`, whose command it runs when the login requests a
lock, each where the flavor has one. An adapter refuses only a stage that needs what the flavor
lacks: a lock, a lock before sleep or a suspension without a login that states its actions, and a
lock or a lock before sleep without a lock screen. It depends on the desktop, `flavors.(flavor).session.desktop`, where the flavor has one,
through whose commands of the display it switches the display off and on, and on the
notifications, `flavors.(flavor).session.desktop.notifications`, and the panels,
`flavors.(flavor).session.desktop.panel`, through whose sender of a notification it sends every
warning: the sender of the notifications where the flavor has them, and else the sender of a panel
that serves the notifications. It dims through the commands `dimming` and `restoration` of the
backlight of the machine, `flavors.(flavor).display.backlight`, where the flavor has one, so a
`dimming` without a backlight is an error of its adapter, and it never knows the tool of the
backlight.
