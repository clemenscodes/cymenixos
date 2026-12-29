# Thinkpad

The adapter `thinkpad` of the port `flavors.(flavor).hardware.battery`. It sets the charge of the
port in the embedded controller of a ThinkPad through the thresholds of `thinkpad_acpi`, in an
invocation of the phase `transition` of every activation, the program `charge.sh`, which runs
after the phase `start` loaded the modules. Its realization in the channel
`drivers` names `thinkpad_acpi` as a module the kernel loads at every start, so the adapter loads no
module itself. The invocation
writes `charge_control_end_threshold` and `charge_control_start_threshold` of every battery whose
thresholds differ from the charge, and prints a line for each battery it sets. It first sets the
start to 0, so the kernel accepts a stop below the start it had. The battery driver of ACPI
registers a battery after its module loads, so the invocation retries every 500 ms for 10 s while a
battery is in its slot and no battery or no threshold is there yet.

The battery of a ThinkPad can be removed, so a machine without one starts on its power supply. The
firmware states in the `status` of every slot, `/sys/bus/acpi/devices/PNP0C0A:*`, whether a battery
is in it, before the kernel registers any. Where every slot is empty, the invocation prints that and
succeeds at once. A battery that is
in its slot and never registers, or has no thresholds, is an error the machine reports and goes on
without. A battery that a person inserts later receives the charge at the next activation.

`thinkpad_acpi` recognizes a ThinkPad by the version of the product in SMBIOS. A firmware that
states it, such as the BIOS of Lenovo, retains the setting `recognition` at `firmware`. A coreboot
whose `CONFIG_MAINBOARD_VERSION` is not `ThinkPad <model>` states another version, such as `1.0`,
and there the module refuses to load, so such a machine states `recognition = "assertion"`, which
hands the kernel the option `force_load=1` of the module.

Its interface states the `device` of the port as its own, and where the port states none, `BAT0`,
the first battery the battery driver of ACPI registers on a ThinkPad.

It is built for the interface `linux` of the system, which it states in its `kernel_interfaces`, and
offers its realization in the channels `drivers` and `root` of that interface, each a list of values
in the structure of its channel.

In a machine that QEMU emulates it offers its removal in the channel `emulation`, since QEMU has neither the embedded controller of a ThinkPad nor a battery.
