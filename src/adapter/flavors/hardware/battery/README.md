# Battery

The port `flavors.(flavor).hardware.battery`: the charge of the battery of a flavor, the percent of
its capacity below which it starts to charge, `charge.start`, and the percent at which it stops,
`charge.stop`. A battery that stays full ages faster, so a laptop that mostly runs on its power
supply states a charge below its capacity, such as `start = 75` and `stop = 80`.

Its `device` names the battery the flavor reports, by its name below `/sys/class/power_supply`,
`BAT0` by default, the first battery the kernel registers, and its interface states that `device`,
so a panel shows the charge of the battery without a name of its own.
