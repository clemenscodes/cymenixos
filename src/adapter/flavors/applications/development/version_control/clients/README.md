# Clients

The port `flavors.(flavor).applications.development.version_control.clients.(client)`, an
`Option`: every program that shows the repositories of a person and changes them through the
version control, each an entry with its adapter, side by side. A client depends on the version
control of its flavor, so a client without one is an error.

The collection names the `default_client`, one of the entries or none, the client another program
starts for the person, such as the manager of files. The interface of every client is its
application: the `command` that starts it, its `desktop_entry`, if it has one, and the
`media_types` it opens.

Its setting `appearance` is the exception of the appearance for every client: every field of the
theme, the cursor and the fonts it states replaces that of the flavor for that client alone, and
none is stated by default.
