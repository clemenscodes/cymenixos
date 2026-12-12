# Thinkpad

The adapter `thinkpad` of the port `flavors.(flavor).hardware.battery`. It sets the charge of the
port in the embedded controller of a ThinkPad through the thresholds of `thinkpad_acpi`, in a step
of every activation, `battery_charge`, the program `charge.sh`. The step loads `thinkpad_acpi`,
writes `charge_control_end_threshold` and `charge_control_start_threshold` of every battery whose
thresholds differ from the charge, and prints a line for each battery it sets. It first sets the
start to 0, so the kernel accepts a stop below the start it had. The battery driver of ACPI
registers a battery after its module loads, so the step retries every 500 ms for 10 s while no
battery or no threshold is there yet.

`thinkpad_acpi` recognizes a ThinkPad by the version of the product in SMBIOS. A firmware that
states it, such as the BIOS of Lenovo, keeps the setting `recognition` at `firmware`. A coreboot
whose `CONFIG_MAINBOARD_VERSION` is not `ThinkPad <model>` states another version, such as `1.0`,
and there the module refuses to load, so such a machine states `recognition = "assertion"`, which
loads the module with `force_load=1`.

Its interface states the `device` of the port as its own.
