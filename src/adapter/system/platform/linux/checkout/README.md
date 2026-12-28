# Checkout

An invocation of the activation of a home that writes a tree of the store in the home of its
account as a writable copy the account owns, such as the configuration of the machine or of an
editor, which the account changes afterwards like any checkout of its sources. It is a function of
the core, and then of the `packages` of the adapter that calls it, the `target`, the absolute path
of the copy in the home of the account, and the `source`, the path of the tree in the store, and it
yields the invocation, which runs the program of `program` with the target and the source.

A role offers the invocation in `activation` of the channel `home` of the interface `linux`, so it
runs once the home is written, with the rights of the account. It copies the source only while
nothing exists at the target, so a freshly installed machine receives the tree on its first
activation, and every later activation leaves the copy and every change the account made to it
untouched. The platform hands it to the declarations as `linux.checkout`, so no adapter imports
another and the invocation exists once.
