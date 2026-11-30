# Keyboard

The port `flavors.(flavor).input.keyboard`: the keyboard of every graphical session of a flavor,
defined once for every program. Its `layout`, its `variant` and its `options` are named as the
registry of keyboard layouts names them, the same names the console of the machine reads, such as
the layout `de`, the variant `nodeadkeys` and the option `ctrl:nocaps`. Its `repetition` states the
`delay` in milliseconds before a key that is pressed repeats, and the `rate` of the repetition in
characters per second; left out, every program repeats as it does by itself. Its interface offers
the same values.
