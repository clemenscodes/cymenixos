# Portals

The port `flavors.(flavor).display.portals`: the frontend of the desktop portals and the backends
that respond for the compositor.

It receives the `backends` of the adapters that bring them, such as a session that brings the
backend of its compositor. A backend states its `package`, its `name`, by which the frontend knows
it, such as `hyprland` or `gtk`, its `desktop`, the desktop it serves alone, such as `hyprland`, or
none for every desktop, and its `interfaces`, the single interfaces of the portals it serves, such
as `org.freedesktop.impl.portal.FileChooser`, or none, where it is a default backend. An adapter
asks the backends of a desktop before those of every desktop.
