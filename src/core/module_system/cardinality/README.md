# Cardinality

How many adapters a port takes, which every port states in its field `adapters`. A port whose
cardinality is `required` takes exactly one adapter, no more and no fewer, wherever the key above
it is stated, and a node of it that selects none is an `adapter_selection_absence`. A port whose cardinality is `optional` takes none or one, and a configuration that
states no node of it still evaluates. A port whose cardinality is `list` takes any number of
adapters side by side, none as well as ten, such as the browsers of an account: its node selects them
by their names in the list `adapter`, such as `adapter = [ "brave" "firefox" ];`, each name once,
retains the settings
of each under `adapters.<name>`, and every adapter it selects is an instance of its own at
`<port>.adapters.<name>`. A setting of the type `selection` names one of the adapters the node
selects, such as `default_browser`. A port whose cardinality is `multiple` takes any number of
entries, each a thing of its own with its name and one adapter, such as the flavors of a machine,
its pools or its tunnels; `multiple` takes the noun of one entry, such as `"flavor"`, by which the
key of the port names its entries, `flavors.(flavor)`, and by which an adapter finds the name of its
entry.
