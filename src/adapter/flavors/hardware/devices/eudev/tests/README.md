# The cases of eudev

Every case implements the adapter `eudev` through the tree of the platform and reads the
realizations it offers: the groups and the directory of rules for the root, the four invocations
of the start for the init in their order, the invocations of the initramfs in their order, and the rules that change with the files and the
packages other adapters offer in the channel `devices`. It also checks that every setting is refused, because the adapter
declares none.
