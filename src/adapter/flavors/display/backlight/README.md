# Backlight

The port `flavors.(flavor).display.backlight`, an `Option`: the brightness of the backlight of the
displays of the machine, which a panel shows and changes and an idle timer dims. A machine without
a backlight, such as a desktop with external screens, leaves it out.

Its interface states the `commands` of the backlight, each the path of a program in the store, so
every role that reads it changes the brightness through these programs alone and never knows the
tool behind them:

- `level` responds with the name of the backlight and its brightness in percent, separated by a
  space, such as `intel_backlight 80`, and exits with an error where the machine has no backlight;
- `setting` takes a percent as its argument, makes the backlight that bright and responds as
  `level` does;
- `dimming` takes a percent as its argument, retains the brightness it finds and lowers it by that
  percent;
- `restoration` returns the backlight to the brightness the last `dimming` retained.
