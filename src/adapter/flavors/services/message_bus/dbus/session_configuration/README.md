# Session configuration

The configuration of a session bus at `/etc/dbus-1/session.conf`, the path `dbus-daemon --session`
reads: the configuration of the package without the line that includes `/etc/dbus-1/session.conf`,
which would include the file in itself, and with `<listen>unix:runtime=yes</listen>` in place of
`<listen>unix:tmpdir=/tmp</listen>`, so the bus listens at `$XDG_RUNTIME_DIR/bus`, and with a
`<servicedir>` of its `service_directory` after the standard directories of services of the session,
so the bus starts the services of the session it names, while a file of the same name in a
standard directory, such as one in the home of an account, still takes precedence. The build fails
where the package states no line to replace or to follow.
