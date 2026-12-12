# Init

The port `flavors.(flavor).startup.init`: process one of a flavor and the supervision of its
services. It receives the services and the steps of the start of other ports, and its interface
states the `program` the activation hands off to. It depends on the logging of its flavor where
the flavor has one, since every adapter of the init connects each service that states a log to
the recorder of the logging; the init itself logs nothing there, and a flavor without a logging
runs its services without logs.

Its settings are what every init realizes, whichever adapter supervises the services.
`services.restart.delay` is the duration a service that ended with an error waits before its
supervisor starts it again, nothing by default, so the supervisor restarts it at its own pace.
`services.readiness.retry` is the `retry` of `process.structures`, the interval and the time bound
by which a service waits for every service it depends on, nothing by default, so a service checks
its dependencies once and ends with an error while one is not ready, which its supervisor answers
with a restart. `shutdown.termination.delay` is the duration between the signal TERM and the
signal KILL to every process that is left at the shutdown, two seconds by default.
