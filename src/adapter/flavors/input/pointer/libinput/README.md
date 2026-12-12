# Libinput

The adapter `libinput` of the port `flavors.(flavor).input.pointer`: the pointer of its user as
libinput, the library of input devices of every graphical session of Linux, handles it. Libinput
reads no file of a user: the compositor of a session sets the acceleration, the scrolling, the
tapping, the hand, the suppression while typing, the emulation of the middle button and the method
of a click of every pointer it opens, so the adapter offers all of them in its interface to the
compositor and contributes nothing else.
