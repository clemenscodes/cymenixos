# wrapper_infrastructure_process_replacement_execve

The adapter of the port `process_replacement` over `execve`: it replaces the process with the
program of an invocation, its first argument as the name of the program and the rest as its
arguments, the environment of the process with the restored variables added. A program that cannot
be started leaves the process as it is and is an error.
