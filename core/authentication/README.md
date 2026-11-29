# Authentication

A policy of factors: a single `factor`, the `conjunction` of policies, their `disjunction`, or the
`threshold` of a count of them. A factor is an adapter of the port `authentication.factor`, such
as a passphrase or a key of FIDO2, and belongs to the machine. The same policy confirms a grant
and unlocks a volume.
