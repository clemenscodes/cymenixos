# Manager

The port `flavors.(flavor).display.manager`: the display manager, which greets an account on a seat
and starts its session.

Its setting `automatic_login`, none by default, starts the session of an `account` without a
greeting. Its `session` names the session by its `desktop_entry`, the file of the session below
the directories of the sessions, such as `hyprland.desktop`, and by its `command`, the command that
starts it, so a manager that starts a session by its file and one that starts it by its command
both find it. Its `repetition` is `single_login` by default, a login once after the start of the
manager, or `repeated_login`, a login again after every logout; a manager that cannot repeat the
login reports `repeated_login` as an error.
