# Cursor

The port `flavors.(flavor).appearance.cursor`: the cursor every program of a flavor shows, defined
once. The adapter is the theme of the cursor, and the setting `size` of the port is its size in
pixels, `16` by default, which every adapter honors. Its interface offers the `name` by which a
program looks the theme of the cursor up, its `size`, the `package` that contains its files, so
a program outside the home of a user, such as a greeter, installs the theme itself, and its
`session_variables`, the variables by which a program finds the theme, so a service that starts
before the session has them, such as a panel, receives them from the port and never names them
itself.
