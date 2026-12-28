# Scarlett2

The adapter `scarlett2` of the port `flavors.(flavor).hardware.peripherals.audio_interfaces`: the
audio interfaces of Focusrite that the driver `scarlett2` of the mixer of the kernel serves, such
as a Scarlett of the fourth generation. The device manager receives one rule for every interface
of the port, by the vendor identifier `1235` of Focusrite and the `serial` of the interface. Once
the controls of the interface appear, the rule runs the program of `controls.sh` with the card of
the interface, its serial and every control its inputs state: the `phantom_power` of an input as
the switch `Line In <position> Phantom Power Capture Switch`, its `gain_decibels` as the volume
`Line In <position> Gain Capture Volume` and its `clip_protection` as the switch
`Line In <position> Safe Capture Switch`, each set through `amixer` of alsa-utils.

Where the inputs of an interface share their phantom power, such as the inputs 1 and 2 of a
Scarlett 2i2, the program sets the switch `Line In 1-2 Phantom Power Capture Switch` that contains
the input, so the input stated last of a group decides it for the group. A phantom power of an
input that no switch contains is an error of the program, which it reports with the serial of the
interface and the position of the input.

The interface switches from its own mode to the mode of the driver some seconds after it appears,
and appears a second time. A phantom power set on the second appearance disconnects the interface
for good, so the program sets the controls once per start of the machine: it creates the stamp
`/run/scarlett2/<serial>` before the first control and does nothing where the stamp exists. The
interface retains the controls in its own memory, so its second appearance already has them. A
second rule retains every interface of the port powered, `power/control` at `on` and no
autosuspend, since a suspended interface drops its audio.

Every audio interface is a device of the resource `audio` of `src/core/permission`, which an
account reaches through its grant, as every other sound card.

It is built for the interface `linux` of the system, which it states in its `kernel_interfaces`, and
offers its realization in the channel `devices` of that interface, each a list of values in the
structure of its channel.
