# Xdg desktop portal

The adapter `xdg_desktop_portal` of the port `flavors.(flavor).display.portals`: the `frontend`
`xdg-desktop-portal` and every backend, those of its setting `backends`, none by default, and those
its port receives, as programs of the hierarchy. The session bus of the account starts the frontend
and the backends on demand from the service files below `/usr/share/dbus-1/services`, so no service
of the account names them.

Every desktop that a backend names has the file
`/etc/xdg/xdg-desktop-portal/<desktop>-portals.conf`, which the frontend reads when
`XDG_CURRENT_DESKTOP` names that desktop: its line `default` names the default backends of that
desktop and then those of every desktop, each in the order of the settings and then of the
contributions, and a line for every interface names the backends of that interface the same way.
The backends of no desktop are the file `/etc/xdg/xdg-desktop-portal/portals.conf` as well, for
every other desktop. A backend that the settings and a contribution, or two contributions, state
alike counts once, so the toolkit of every user may contribute the same backend. A file without a default backend states no line `default`, and without a
backend there is no file, so the frontend chooses its backends by itself.

Where its `opening` is `portal` instead of `application`, its default, in which `xdg-open` starts
the application of a file or an address itself, `xdg-open` opens files and addresses through the
portal: xdg-utils of nixpkgs reads the variable `NIXOS_XDG_OPEN_USE_PORTAL`
of every session for it.
