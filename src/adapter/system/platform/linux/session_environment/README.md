# Session environment

The variables of the sessions, the one location that merges what the adapters offer, for the root of
a flavor and for the home of every user alike. It takes a record for every
provider, the `path` of the provider and the `variables` it states, and yields `variables`,
the value of every variable by its name, and `errors`. A variable that several providers state is
single valued unless one of them states its `separator`, such as `:` for a list of directories:
then every value joins with that separator in the order of the providers. Two different values
of a single valued variable are an `offer_collision` that names the variable and both
providers, and two equal values are one. `escaped_value` escapes the backslash, the quote and
the backtick of a value, so a value is written inside the double quotes of a shell as it is, while
a reference such as `${XDG_RUNTIME_DIR}` still expands.
