# Permission

What a principal may do while the machine runs. A `resource` has its `resource_kind`, whose
actions are a closed set and whose escalations equal the authority of the machine, and its
`owner`, the machine or an account. A `grant` gives a resource and some of its actions under a
`condition`; an escalation needs its `acknowledgement`. A `role` is a named bundle of grants, and
an `authorization` gives every account its roles and its own grants.

`errors` refuses an action the kind lacks, an escalation without acknowledgement, and, in the
authorization of an account, a grant of a resource that account does not own. `effective_grants`
lists what an account may do and through which role.
