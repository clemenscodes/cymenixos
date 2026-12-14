# Updates

The port `flavors.(flavor).hardware.firmware.updates`: the service that finds new firmware for the
devices of a flavor in the catalogs of their vendors and installs it, such as a new firmware of
the system board, of a disk or of a dock. Its `catalog` states whether the firmware it offers
includes the `testing_release`: false by default, the firmware its vendors released alone, or true,
which adds the firmware its vendors still test. Its `refresh` states when the service refreshes the
catalog: every hour, or every day at its `hour` where it states one, at its `minute`, 0 by default,
and then up to its `delay_bound` later at random, a `duration` of one hour by default.

The service is a resource of the kind `service_endpoint` of the machine. Its action `use` lists
the devices and the firmware the catalog offers for them, and its action `administer` installs
firmware, an escalation, since firmware runs beneath the operating system with the authority of
the machine.
