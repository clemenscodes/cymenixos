# Applications

The applications on Linux, beside `src/core/applications`. `application` is how the desktop of
Linux names an application, the structure of the channel `applications`: `command`, the command
that starts it, the same text as the `command` of the application its port offers, by which a
reader pairs the two, `desktop_entry`, the name of its desktop entry in the format of
freedesktop.org, none by default, by which the associations of media types name it, and
`window_class`, the class of its main window, the `app_id` of Wayland or the class of X11, such as
`kitty`, none by default, by which the desktop names its windows in rules and swallowing. The media
types an application opens are no part of it, since its port states them.
