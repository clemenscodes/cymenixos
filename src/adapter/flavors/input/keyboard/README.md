# Keyboard

The port `flavors.(flavor).input.keyboard`: the keyboard of every graphical session of a flavor,
defined once for every program. Its `model`, its `layout`, its `variant` and its `options` are
named as the registry of keyboard layouts names them, the same names the console of the machine
reads, such as the model `pc105`, the layout `de`, the variant `nodeadkeys` and the option
`ctrl:nocaps`; without a model, every program retains the model it assumes by itself. Its
`repetition` states the `delay` in milliseconds before a key that is pressed repeats, and the
`rate` of the repetition in characters per second; left out, every program repeats as it does by
itself. Its `bindings` state the `style` of the key bindings of every program that offers more than
one, `vim_style` or `standard_style`, as `core.input` states them, none by default, so every program
retains its own.

Its interface offers the same values and its `registry`, the `directory` of the registry of
keyboard layouts its adapter ships, which a program that compiles its keymap from another
registry, such as a launcher of games that brings its own libraries, reads instead.
