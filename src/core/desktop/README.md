# Desktop

The concepts every desktop and every role of a desktop share: a
`chord`, the `modifiers` and the `key` an account presses together, and a `key_binding`, a chord with
the `command` it runs, its `repetition`, false by default where it fires once, or true where it fires again while the account retains the
chord pressed, and its `lock_validity`, false by default or true where it also
works while the session is locked. A role that binds a chord of its own, such as a recorder or a
picker of colors, states it as a setting of this structure, so a machine moves it and the desktop
refuses two equal ones.

`notifications` is the presentation of the notifications of an account, which the port of the
notifications and a panel that serves them state alike: the `position` of the popups, its `horizontal_alignment`, `right`, and its `vertical_alignment`, `top`, by default,
the `expiry` of a notification by its urgency, `low_urgency` after 5 seconds, `normal_urgency`
after 10 seconds and `critical_urgency` never, the `width` of a `popup`, 500 pixels, and the `transition`
of a popup, 200 milliseconds.

`notification_service` is what a service of notifications offers the roles that send to it: its
`sender`, the path of a program that sends a notification to the running service with a summary and
an optional body, as `notify-send` does. The port of the notifications states it as its interface,
and a panel states it in the `notifications` of its interface where the panel serves them itself.
