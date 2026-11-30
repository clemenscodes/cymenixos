# Libinput

The adapter `libinput` of the port `flavors.(flavor).input.pointer`: the pointer of its user as
libinput, the library of input devices of every graphical session of Linux, handles it. Libinput
reads no file of a user: the compositor of a session sets the profile of the acceleration and the
direction of scrolling of every pointer it opens, so the adapter offers both in its interface to
the compositor and contributes nothing else.
