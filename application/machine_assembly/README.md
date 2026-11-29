# Machine assembly

The use case `machine_assembly` assembles the configuration of a machine, whose authority is the
machine, against the structures of a composed domain. It checks the whole value, the environments
the machine declares for its accounts included, then the permissions of the machine and of every
declared environment. It assembles the machine without those environments, and every declared
environment as a configuration of its own account, so a selection of an environment never becomes
a node of the machine. An error inside an environment keeps its full path in the machine.
