# Session environment

The variables of the sessions, the one place that merges what the ports contribute, for the file
hierarchy of a flavor and for the home of every user alike. It takes a record for every
contributor, the `path` of the contributor and the `variables` it states, and yields `variables`,
the value of every variable by its name, and `errors`. A variable that several contributors state is
single valued unless one of them states its `separator`, such as `:` for a list of directories:
then every value joins with that separator in the order of the contributors. Two different values
of a single valued variable are a `contribution_collision` that names the variable and both
contributors, and two equal values are one. `escaped_value` escapes the backslash and the quote of
a value, so a value is written inside quotes as it is.
