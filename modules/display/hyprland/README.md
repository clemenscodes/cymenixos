# Portal of Hyprland

The portal connects to PipeWire once. After a restart of PipeWire every screencast would fail and ask
for the screen again, so the portal stops and starts together with PipeWire.

The portal stores which screen an application may share in `~/.local/share/xdg-desktop-portal-hyprland`, which is
persisted, so it asks once and not after every start.
