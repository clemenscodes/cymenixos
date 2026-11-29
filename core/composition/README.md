# Composition

Composes the general domain from the packages of concepts. Every extension states its `fields`
and its `specifications`. The fields of `environment_extensions` extend the open structure
`environment`, and their places take ports with the marker of an account; the fields of
`machine_extensions` extend the open structure `machine`, beside its `accounts` and its
`authorization`, and their places take ports with the marker of the machine. The fields of
`account_extensions` extend the open structure `account`, such as its login. A place of the other
authority is an `authority_mismatch`, a place without a marker an `authority_absence`, and both
land in `declaration_errors`, beside the errors of every extension.
