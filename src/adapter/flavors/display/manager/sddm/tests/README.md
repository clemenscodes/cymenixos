# The cases of SDDM

Every case checks the settings of SDDM and the realizations it offers for a small node and a login
whose actions are their own paths, with packages whose text is their own path and files whose text
is their content as JSON, and compares the outcome with its expectation. The greeter follows the
name and the palette of the theme: Catppuccin Macchiato with blue selects its own greeter and
accent, a theme the greeters do not name selects none, and a greeter declared by the name of a
theme selects the accent nearest to its palette.

The session of an automatic login finds its desktop entry in the channel `applications` by the
command of its start, and a session without one there is an error that states no login.

A case reads that it offers the channel `probes` beside its other channels.
