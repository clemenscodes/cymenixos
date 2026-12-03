# Xdg desktop portal

The adapter `xdg_desktop_portal` of the port `flavors.(flavor).display.portals`: the `frontend`
`xdg-desktop-portal` and its `backends`, by default those of Hyprland and of GTK, as programs of the
hierarchy. The session bus of the account starts the frontend and the backends on demand from the
service files below `/usr/share/dbus-1/services`, so no service of the account names them.

Every preference of its `preferences` names the `backends` the frontend queries: its
`defaults`, which it queries first, and the backends of single `interfaces`, such
as `org.freedesktop.portal.FileChooser`. A preference for a desktop is the file
`/etc/xdg/xdg-desktop-portal/<desktop>-portals.conf`, which the frontend reads
when `XDG_CURRENT_DESKTOP` names that desktop, and a preference without a desktop is
`/etc/xdg/xdg-desktop-portal/portals.conf`, for every other desktop. By default, Hyprland prefers
the backend of Hyprland and falls back to the one of GTK.

Where its `opening` is `portal` instead of `application`, its default, in which `xdg-open` starts
the application of a file or an address itself, `xdg-open` opens files and addresses through the
portal: xdg-utils of nixpkgs reads the variable `NIXOS_XDG_OPEN_USE_PORTAL`
of every session for it.
