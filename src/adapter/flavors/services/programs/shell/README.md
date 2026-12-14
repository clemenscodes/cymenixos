# Shell

The adapter `shell` of the port `flavors.(flavor).services.programs.(program)`: a service of the
name of its entry whose program is a shell program of the platform that runs the `invocations` of
its port in their order, then hands off to its `handoff`, and runs its `rescue` where an invocation
ends with an error, so a machine runs a program of its own under its init without a script of its
own. A program whose `output` is `log` states a log of the name of its entry, and one whose
`output` is `console` states none. It offers that service as its realization in the channel
`services` of the interface `linux`.
