# wrapper_infrastructure_capability_controller_linux

The adapter of the port `capability_controller` for Linux, through `capget`, `capset` and
`prctl(PR_CAP_AMBIENT, PR_CAP_AMBIENT_RAISE)` of `rustix`. It reads the permitted set of the
process and raises capabilities into the inheritable set and then, one by one, into the ambient
set, which the kernel admits only for a capability both permitted and inheritable. After `execve`
of a program without file capabilities, the ambient set becomes its permitted and effective set,
and the program runs outside the secure mode of the loader.
