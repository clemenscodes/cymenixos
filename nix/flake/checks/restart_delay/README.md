# Restart delay

Runs the `finish` of the two adapters that supervise services with runit, the init `runit` and
`account_services`, below a real `runsv`, with a delay of ten minutes, and refuses one that
restarts a service otherwise than its cases state. A service that fails, that a crash ends or that
the kernel kills waits for the delay. A service that ends with success or receives the signal TERM
starts again without it, and a service that `sv` stops stays down.

A case never measures a duration: a service whose second start arrives did not wait, and one whose
`finish` has become `sleep` waits.
