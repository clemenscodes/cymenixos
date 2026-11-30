# Session configuration

The configuration of a session bus at `/etc/dbus-1/session.conf`, the path `dbus-daemon --session`
reads: the configuration of the package without the line that includes `/etc/dbus-1/session.conf`,
which would include the file in itself.
