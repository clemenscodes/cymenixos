# Plan file

Writes a plan of the concept `process` as an executable file: its first line names
`cymenixos plan` as its interpreter, and the rest is the plan as JSON, every absent value left
out. Such a file is a program of its own, so the kernel, a service manager or another plan starts
it directly.
