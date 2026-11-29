# plan_adapter_process_replacement_execve

The adapter of the port `process_replacement` that replaces the running process by a program
through `execve`, so the program keeps its process identifier, as the first process of the
machine needs. It returns only with the error of the replacement.
