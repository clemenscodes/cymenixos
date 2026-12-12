# plan_core_plan

The domain of a plan: its steps, each an invocation of a program with its arguments, its
environment, the steps it follows and its retry; the handoff that replaces the process once every
step has succeeded; and the rescue that replaces it when a step fails. A plan orders its steps by
the steps each follows, and refuses a step named twice, a predecessor that no step names, and a
cycle. A retry states the interval between two attempts and the time bound, the time since the
first attempt within which every attempt starts, so a step whose attempts take long runs less
often, never longer. An interval below 10 milliseconds counts as 10 milliseconds, so a step never
spins. The layer is the domain, and it declares no port.
