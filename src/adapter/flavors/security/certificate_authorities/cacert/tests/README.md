# The cases of cacert

Every case calls the implementation of the adapter `cacert` for a node with and without
exclusions, and compares the paths of the bundle and of the trust source it hands the hierarchy, and
the difference an exclusion makes, with its expectation.
