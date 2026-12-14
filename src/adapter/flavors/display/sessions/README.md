# Sessions

The port `flavors.(flavor).display.sessions.(session)`: the sessions the display manager offers.
Every entry is a compositor with the programs it needs.

Every session offers its `start` in its interface: its `command`, the command that starts it, so a
display manager finds it by the name of its entry. The port knows no file of a session: an adapter
for Linux offers the desktop entry of its session, its file below the directories of the sessions,
such as `hyprland.desktop`, in the channel `applications` of the interface `linux`, beside that
command, so a display manager for Linux that starts a session by its file finds it there.
