# Auto cpufreq

The adapter `auto_cpufreq` of the port `flavors.(flavor).hardware.processor.frequency_scaling`. It
runs the daemon that sets the frequency and the governor of the processor by its load and its
power source as the service `auto_cpufreq`.

The daemon runs the tools of the system by name, so its search path names every one it calls while
it runs: bash, which runs its script `cpufreqctl.auto-cpufreq`, the core utilities, such as `cat`,
`nproc` and `date`, `grep`, which reads `/proc/cpuinfo`, and `lsmod` of kmod, through which it
finds the driver of the battery of a laptop. Without `lsmod` the daemon ends at its start, and the
service manager starts it again and again.

Its `power_sources` state, for the `charger` and the `battery`, the `governor` the daemon sets on
that power source and its `turbo`: true, which always boosts, or false, which never does. Each is
none by default, the choice of the daemon itself, which boosts by the load where the `turbo` is
none, and only a declared one becomes a line of `/etc/auto-cpufreq.conf`, which the machine has only where
a power source states one.

It is built for the interface `linux` of the system, which it states in its `kernel_interfaces`, and
offers its realization in the channels `services` and `root` of that interface, each a list of
values in the structure of its channel.

It offers the probe `auto_cpufreq` in the channel `probes`, which expects auto-cpufreq to run.
