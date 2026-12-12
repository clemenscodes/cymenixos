# Pointer

The port `flavors.(flavor).input.pointer`: the behavior of every pointer of the graphical sessions
of a flavor, the mouse and the touchpad, defined once for every program. Every setting is none by
default, which leaves its behavior to the device and to the program that opens it.

- `acceleration` is `adaptive_profile`, where the pointer moves farther the faster the hand moves,
  or `flat_profile`, where it moves as far as the hand at every speed.
- `scrolling` is `traditional_scrolling`, where the content moves against the fingers, or
  `natural_scrolling`, where it moves with them.
- `tapping` is `presence`, where a tap on a touchpad clicks, or `absence`, where only a press
  clicks.
- `handedness` is `right_hand` or `left_hand`, which swaps the buttons for a person who points with
  the left hand.
- `typing.suppression` is `presence`, where a touchpad ignores the fingers while the keyboard
  types, or `absence`.
- `middle_button.emulation` is `presence`, where pressing the left and the right button together
  clicks the middle button, or `absence`.
- `click.method` is `button_areas`, where the area of a touchpad under the finger decides the
  button, or `finger_count`, where the count of the fingers on the touchpad decides it.

Its interface offers the same values to every program that configures the pointer itself, such as
a compositor or the compositor of a greeter.
