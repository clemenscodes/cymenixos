# transition_core_generation

The domain of the manifest of a generation: for every node the dotted path of its instance, such
as `flavors.console.startup.kernel`, its adapter, its digest, the cost of replacing its adapter
and the cost of a change of every setting. The cost of the change from one manifest to the next is
the highest cost of any instance: replacing an adapter costs the cost of its port, a change of
settings the highest cost of its settings, an instance whose adapter and settings both change the
higher of the two, and no change costs `Sameness`. The manifest also records every effective grant
of its flavor generation, with the mechanisms that realize it, as `transition_core_permission`
states a grant, and the `Home` of every account, its name and every managed path of its home, each
an entry as `transition_core_entry` states it.
