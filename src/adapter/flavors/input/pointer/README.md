# Pointer

The port `flavors.(flavor).input.pointer`: the behavior of every pointer of the graphical sessions
of a flavor, the mouse and the touchpad, defined once for every program. Its `acceleration` is
`adaptive_profile`, where the pointer moves farther the faster the hand moves, or `flat_profile`,
where it moves as far as the hand at every speed. Its `scrolling` is `traditional_scrolling`,
where the content moves against the fingers, or `natural_scrolling`, where it moves with them.
A setting left out leaves the behavior to the device. Its interface offers the same values.
