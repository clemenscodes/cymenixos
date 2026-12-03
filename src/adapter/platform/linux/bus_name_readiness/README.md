# Bus name readiness

The function that makes a service of the init ready once its daemon owns a name on the bus of the
system. It takes the name, such as `org.freedesktop.PolicyKit1`, and yields the readiness of a
service, a probe that runs `bus-name-presence` with that name: the program asks the bus whether the
name has an owner and succeeds only then. Until the socket of the bus exists, the bus does not
run yet, and the program fails at once without asking it, so the init, which repeats the probe
while the service still waits for the bus, finds the service not ready instead of an error; every
error of the question itself still reaches the console. A service that depends on such a service starts only once
its daemon answers on the bus, since the bus starts no service of its own.
