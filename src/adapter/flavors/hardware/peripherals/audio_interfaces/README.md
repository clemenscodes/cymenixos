# Audio interfaces

The port `flavors.(flavor).hardware.peripherals.audio_interfaces`, an `Option`: the audio interfaces
of a flavor, the external devices that turn the signal of a microphone or an instrument into audio
the machine records and its audio into the signal of speakers and headphones, with the controls
of their inputs, which the flavor sets every time an interface appears. Its node selects a list of
adapters, side by side, such as the driver of the interfaces of Focusrite beside the driver of those
of another maker.

Its `devices` name every interface by its role, such as `studio`, with the `serial`
that distinguishes it from every other device, and its `inputs` by their roles, such as
`microphone`. Every input states its `position` on the interface, from 1, and its `controls`:
its `gain_decibels`, its `phantom_power`, `absence` or `supply`, the 48 volts that a condenser
microphone or an inline preamplifier needs, and its `clip_protection`, `inactivity` or `activity`,
where the interface lowers its own gain before a sudden peak clips. A control the configuration
leaves out keeps the value the interface stored.

Every audio interface is a device of the resource kind `audio`, whose only action, `use`, a grant
of `flavors.(flavor).security.authorization` gives an account.
