# Cardinality

How many adapters a port takes, which every port states in its field `adapters`. A port whose
cardinality is `required` takes exactly one adapter, no more and no fewer, wherever the key above
it is stated. A port whose cardinality is `optional` takes none or one, and a configuration that
states no node of it still evaluates. A port whose cardinality is `multiple` takes any number of
adapters side by side, none as well as ten, each in an entry of its own that a configuration names
by its directory, such as the browsers of a person; `multiple` takes the noun of one entry, such as
`"browser"`, by which the key of the port names its entries, `browsers.(browser)`, and by which an
adapter finds the name of its entry.
