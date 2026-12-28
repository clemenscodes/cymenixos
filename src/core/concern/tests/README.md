# The cases of the concern

Every case binds an interface of a concern with an exception and compares the bound interface
with its expectation: a stated field wins, a field left out retains the concern, a nested set and a
map are bound key by key, a concern the role does not receive stays absent, and an exception of
`null` declines its concern.
