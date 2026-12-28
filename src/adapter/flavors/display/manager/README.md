# Manager

The port `flavors.(flavor).display.manager`: the display manager, which greets an account on a seat
and starts its session.

Its setting `automatic_login`, none by default, starts the session of an `account` without a
greeting. Its `session` is the name of an entry of `flavors.(flavor).display.sessions`, such as
`hyprland`, on whose sessions the manager depends, and the manager starts it by the `start` that
session offers, its `command`, or by the desktop entry its adapter for Linux offers beside that
command in the channel `applications`, so no configuration repeats the file or the
command of a session; a name no session of the flavor has is an error at the adapter. Its
`repetition` is false by default, a login once after the start of the
manager, or true, a login again after every logout; a manager that cannot repeat the
login reports a `repetition` as an error.

Its setting `memory` states whether the greeter selects the last `account` and its last `session`
again at the next greeting, each true or false, and none by default, so every manager
retains the memory it has by itself.

The manager reads the appearance of the flavor: its `theme`, `flavors.(flavor).appearance.theme`,
its `cursor`, `flavors.(flavor).appearance.cursor`, and its font of text,
`flavors.(flavor).appearance.fonts.text`, each where the flavor has one, and its setting
`appearance` is the exception of the appearance of `core.appearance` for the greeter alone, which
an adapter lays over each through `core.concern`, so a greeter retains its own look where the
exception declines a concern. It reads the region of the flavor, `flavors.(flavor).region`, where
the flavor has one, in the same way, with its setting `region`, the exception of the region of
`core.region`, so a greeter shows the clock of the region unless the exception declines it. Its
setting `input` is the exception of the input of `core.input`, its `keyboard` and its `pointer`,
which an adapter that reads the input of the flavor lays over it in the same way, so a greeter
types with another model or other options than the desktop, or retains its own keyboard and pointer
where the exception declines them. Each
of these roles belongs to an account, so the manager reads them for every user and an adapter takes
the value every user shares through `core.appearance.shared_interface`, and none where the users
differ, since the greeter serves them all.
