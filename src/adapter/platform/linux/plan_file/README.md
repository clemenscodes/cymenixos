# Plan file

Writes a plan of the concept `process` as an executable file: its first line names
`cymenixos plan` as its interpreter, and the rest is the plan as JSON, every absent value left
out. Such a file is a program of its own, so the kernel, a service manager or another plan starts
it directly.

A plan that names a step twice, or a step whose predecessor names no step of the plan, fails its
evaluation with the name of that step, since the plan runner refuses such a plan only when it runs,
and a plan of the start would then end the init in a panic of the kernel.
