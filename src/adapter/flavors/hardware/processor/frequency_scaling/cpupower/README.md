# Cpupower

The adapter `cpupower` of the port `flavors.(flavor).hardware.processor.frequency_scaling`. It
sets one fixed governor of the processor, its setting `governor`, `performance`, `powersave`,
`schedutil`, `ondemand` or `conservative`, through `cpupower frequency-set --governor` in a step of
every activation, `processor_governor`, the program `governor.sh`, for every processor at once, and
runs no daemon. cpupower writes a line for every processor it sets, so the step keeps its report
and shows it only where cpupower fails, and a switch reports no line for each processor. A desktop
that always runs at the highest frequency, such as one that streams its display, states
`performance`; a laptop that follows its load and its battery takes the adapter `auto_cpufreq`
instead. `cpupower` is a program of the generation as well.
