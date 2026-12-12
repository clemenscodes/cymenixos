# plan_adapter_clock_instant

The adapter of the port `clock` over the monotonic clock of the standard library: it reads the time
since its own creation, which the retry of a step compares with its time bound.
