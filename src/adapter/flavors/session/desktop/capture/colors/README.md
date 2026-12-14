# Colors

The port `flavors.(flavor).session.desktop.capture.colors`, an `Option` of a list of adapters:
every program that picks the color of a point of the screen, side by side, which its node selects
by name in `adapter`, such as `adapter = [ "hyprpicker" ];`, with the settings of each under
`adapters.<name>`.

Its settings state what an account decides about a picked color, whatever program picks it: the
`picking` of its `chords`, the chord of the desktop that starts the picker, with its `modifiers`
and its `key`, or none, the default; the `format` of the color, `hex`, the default, `rgb`, `hsl`,
`hsv` or `cmyk`; and its `clipboard`, a boolean, whose `true` copies the color into the
clipboard, `false` by default. Its interface offers the `key_bindings` of its
chords, which the desktop reads.
