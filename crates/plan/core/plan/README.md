# plan_core_plan

The domain of a plan: its steps, each an invocation of a program with its arguments, its
environment, the steps it follows and its retry; the handoff that replaces the process once every
step has succeeded; and the rescue that replaces it when a step fails. A plan orders its steps by
the steps each follows, and refuses a step named twice, a predecessor that no step names, and a
cycle. The layer is the domain, and it declares no port.
