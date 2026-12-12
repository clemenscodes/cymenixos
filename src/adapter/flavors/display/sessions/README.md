# Sessions

The port `flavors.(flavor).display.sessions.(session)`: the sessions the display manager offers.
Every entry is a compositor with the programs it needs.

Every session offers its `start` in its interface: its `desktop_entry`, the file of the session
below the directories of the sessions, such as `hyprland.desktop`, and its `command`, the command
that starts it, so a display manager that starts a session by its file and one that starts it by
its command both find it by the name of its entry.
