# Init

The port `flavors.(flavor).startup.init`: process one of a flavor and the supervision of its
services. It receives the services and the invocations of the start and of the shutdown of other
ports, and the probes of
their readiness that a port of the flavor offers every service, such as the probe of a name on the
message bus, which the message bus hands it, so a service states the name it owns and never a
program of the bus. It composes the root of its flavor as well: no other port builds the files of
the root of a flavor, so the adapter of the init reads what its flavor offers for its root and,
on Linux, what the bootloader of the machine offers in the channel `bootloader` where it has one,
for the work the bootloader does at every activation, boot and signature. The port depends on no
other port. Its interface states the `program` the
activation hands off to and the `generation_entries`, the entries of the generation of its flavor
that it composes, an opaque list of names and paths, which the platform joins with the kernel,
the initramfs, the boot entry, the manifest and the homes of the flavor. An adapter that supervises services, such as
`runit`, depends on the logging of its flavor where the flavor has one and connects each service that states a log to
the recorder of the logging; a flavor without a logging
runs its services without logs.

Its interface also states the `kernel_restart_probe` of an adapter, the path of a program that
ends successfully where the init that runs the machine at that moment starts a kernel that kexec
loaded at its restart, and with an error where it restarts into itself, or none where the adapter
offers no such program. A program that loads a kernel, such as `memory-start` of the platform,
runs it before it restarts the machine, so it knows no adapter of the init.

Its settings are what every init realizes, whichever adapter supervises the services.
`services.restart.delay` is the duration a service that ended with an error waits before its
supervisor starts it again, nothing by default, so the supervisor restarts it at its own pace.
`services.readiness.retry` is the `retry` of `process.structures`, the interval and the time bound
by which a service waits for every service it depends on, every 100 milliseconds for at most ten
seconds by default, so a service that starts before its dependency is ready waits for it instead of
ending with an error; only a dependency that stays unready past the bound ends it, which its
supervisor answers with a restart. `shutdown.termination.delay` is the duration between the signal TERM and the
signal KILL to every process that is left at the shutdown, two seconds by default.
