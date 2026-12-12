# The cases of mesa

Every case implements the adapter `mesa` through the tree of the platform and reads what it hands
to the hierarchy: the programs, the paths of the libraries and of the backends, and what the
drivers of 32 bits add, a link and two directories of configuration, and what its interface
offers. It also checks the values of
the settings that must not be expressible.
