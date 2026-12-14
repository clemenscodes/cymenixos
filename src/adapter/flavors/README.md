# Flavors

The port `flavors.(flavor)`: every flavor of a machine, a configuration the account chooses at boot,
such as `desktop` and `gaming` with the CachyOS kernel. A flavor contains only what can be switched
between two boots without risk. The collection states `default_flavor`, the flavor the bootloader
starts where nobody chooses. A flavor has nothing to implement, so it has no adapter, and every
machine has at least one.
