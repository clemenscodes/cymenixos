# Assembly

The use case `assembly` checks a configuration against its structure and its specifications, gathers its selections into
nodes by their digest, resolves the dependencies of every node, refuses a cycle, runs every
implementation with its filled settings, the interfaces of its dependencies and the
contributions it receives, checks every contribution and interface, and yields the interfaces,
the contributions and the manifest. It returns its errors in stages, so an error never hides
behind a consequence of an earlier one.
