# Step necessity

Runs three programs that `invocation_program` writes, each with an invocation that fails: a start
that can go without it must report the error once, run the next invocation and hand off; a start
that needs it must hand over to its rescue; and a switch that can go without it must run the next
invocation and still end with the status 1.
