# transition_core_generation

The domain of the manifest of a generation: for every node its port, its adapter, its digest, the
cost of replacing its adapter and the cost of a change of every setting. The cost of the change
from one manifest to the next is the highest cost of any port: replacing an adapter costs the
cost of its port, a change of settings the highest cost of its settings, and no change costs
`Sameness`.
