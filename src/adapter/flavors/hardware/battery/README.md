# Battery

The port `flavors.(flavor).hardware.battery`: the charge of the battery of a flavor, the percent of
its capacity below which it starts to charge, `charge.start`, and the percent at which it stops,
`charge.stop`. A battery that stays full ages faster, so a laptop that mostly runs on its power
supply states a charge below its capacity, such as `start = 75` and `stop = 80`.
