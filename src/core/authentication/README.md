# Authentication

A policy of factors: a single `factor`, the `conjunction` of policies, their `disjunction`, or the
`threshold` of a count of them. A factor names an entry of the collection of factors the policy
belongs to, such as `authentication.factor "phrase"` for the entry `phrase` of
`system.storage.unlocking.factors`, and is never an adapter. The same policy confirms a grant
and unlocks a volume.

`factor_errors` yields an error for every factor a policy names that is no entry among the names it
receives, at the path of the factor in the policy. `alternatives` yields the names of the factors a
policy tries one after the other, a single factor or a disjunction of factors, and none for a
policy of another form.

The specification of `policy` refuses a policy that states what its variant does not take, each at
the field that breaks it: a `factor` names its factor and states no policies and no count, a
`conjunction` and a `disjunction` combine at least two policies and state no factor and no count,
and a `threshold` states no factor and a count between 1 and the count of its policies, with a
`variant_field_absence`, a `variant_field_excess`, a `member_count_mismatch` or a
`threshold_mismatch`.
