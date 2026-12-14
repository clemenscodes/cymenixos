# Opening

The port `flavors.(flavor).applications.associations.opening`, an `Option`: the program that opens
a link or a file in the application the associations of an account name for it. An account has one
such program in a flavor at a time. Its interface offers that `program`, the path of a program in
the store that takes the link or the file as its argument, so every other adapter that opens a
link or a file, such as a panel for the link of a notification or a mail client for a part in
HTML, reads it from this port and names no tool itself. Where an account has no opening, such an
adapter opens nothing.

Its setting `route` states how the program reaches the application: `application`, its default,
where the program starts the application itself, or `portal`, where it hands the link or the file
to the desktop portal. The route `portal` requires a backend of
`flavors.(flavor).display.portals` that serves the opening of links and files, such as
`org.freedesktop.impl.portal.OpenURI`.

The opening depends on no role, so every role may read it, also one that the associations read.
