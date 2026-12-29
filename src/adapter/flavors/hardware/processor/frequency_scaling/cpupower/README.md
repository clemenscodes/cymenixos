# Cpupower

The adapter `cpupower` of the port `flavors.(flavor).hardware.processor.frequency_scaling`. It
sets one fixed governor of the processor, its setting `governor`, `performance`, `powersave`,
`schedutil`, `ondemand` or `conservative`, through `cpupower frequency-set --governor` in an invocation
of the phase `transition` of every activation, the program `governor.sh`, for every processor at
once, and runs no daemon. cpupower writes a line for every processor it sets, so the invocation
retains its report
and shows it only where cpupower fails, which a start reports and goes on without, and a switch reports no line for each processor. A desktop
that always runs at the highest frequency, such as one that streams its display, states
`performance`; a laptop that follows its load and its battery takes the adapter `auto_cpufreq`
instead. `cpupower` is a program of the generation as well.

It is built for the interface `linux` of the system, which it states in its `kernel_interfaces`, and
offers its realization in the channel `root` of that interface, each a list of values in the
structure of its channel.

In a machine that QEMU emulates it offers its removal in the channel `emulation`, since it sets the frequency through a driver of the processor that QEMU does not emulate.
