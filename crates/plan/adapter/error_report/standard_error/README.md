# plan_adapter_error_report_standard_error

The adapter of the port `error_report` that writes the error of a step to the standard error as
the line `error: cymenixos plan: step <step> failed (<status>)`, such as `exit 1`. Where the plan runs as the first process of the machine and `/dev/kmsg` exists, the line
reaches the log of the kernel as an error instead, which shows it on the console as well, so
`dmesg` keeps every step that failed at the start.
