# wrapper_infrastructure_session_source_etc_environment

The adapter of the port `session_source` over `/etc/environment`, the file root owns, whose
variables `pam_env` gives every session. Every line is `NAME=value`, a name of letters, digits and
`_`, and its value as written; an empty line and a line that starts with `#` state nothing, and
every other line is an error with its position.
