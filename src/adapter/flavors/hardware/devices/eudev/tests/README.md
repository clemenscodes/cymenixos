# The cases of eudev

Every case implements the adapter `eudev` through the tree of the platform and reads the
contributions it yields: the groups and the directory of rules for the hierarchy, the three steps
of the start for the init in their order, and the rules that change with the files and the
packages other ports contribute. It also checks that every setting is refused, because the adapter
declares none.
