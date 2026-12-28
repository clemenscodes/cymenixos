# Brightnessctl

The adapter `brightnessctl` of the port `flavors.(flavor).display.backlight`: brightnessctl, which
reads and writes the brightness of the backlight below `/sys/class/backlight`. Every command
names the class `backlight`, since the first device brightnessctl finds without it may be the
light of a keyboard. Its interface states four programs:

- `backlight-level` reads `brightnessctl --class=backlight --machine-readable info` and responds
  with the name of the device and its percent, or exits with an error where no backlight exists;
- `backlight-setting` sets the percent of its argument and responds as `backlight-level` does;
- `backlight-dimming` retains the brightness through `--save` and lowers it by the percent of its
  argument;
- `backlight-restoration` returns to the retained brightness through `--restore`.

It offers its realization in the channels `devices` and `root` of the interface linux: the rules
of the package, which let the group `video` write the brightness, and brightnessctl. Its setting `package` names brightnessctl,
the one of nixpkgs by default.
