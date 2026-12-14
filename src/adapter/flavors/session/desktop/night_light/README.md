# Night light

The port `flavors.(flavor).session.desktop.night_light`, an `Option`: the color temperature and
the brightness of the displays of an account, such as hyprsunset.

Its settings state the range an account moves the light in. The `temperature` is the range of the
warm light in Kelvin, its `minimum` and `maximum`, the `warmth` the warm light starts with and the
`increment` of a change, by default 1000, 20000, 6000 and 100. The `brightness.increment` is a percent, 1 by
default.

Its interface states that range again, its `temperature` and its `brightness`, so a panel shows
its sliders within it, and the `commands` of the light, each the path of a program in the store:

- `temperature` takes a temperature in Kelvin as its argument and makes the light that warm;
- `identity` returns the colors of the displays to neutral;
- `brightness` takes a percent as its argument and dims the displays to it, down to black;
- `status` exits with success where the light responds, and with an error where it does not yet,
  so a panel applies its state once the light is there.

A panel reads this interface, so it changes the light through these programs alone and never knows
the program behind them.
