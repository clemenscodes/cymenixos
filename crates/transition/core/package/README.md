# transition_core_package

The domain of a package in the hierarchy. A package of the store is copied once into a directory
of its own below `/usr/lib`, named by its digest and its name, and every reference to a package of
its closure becomes the place of that package in the hierarchy, so nothing that runs reaches the
store.

- `Closure` is every package with its references, in an order where every package follows
  the packages it references.
- `ReferenceRewriting` replaces every reference to a package of the store with its place, padded
  with slashes to the same length, so an executable keeps every offset and stays valid.
- `PackageTree` and `PackageRecord` are the records a package is hashed as: its licenses, its name,
  its version and the tree of its content after the rewriting, with every reference to itself
  replaced by a fixed placeholder.
- `PackageDigest` is the first 160 bits of that hash in the base32 alphabet of Nix, 32 characters
  like the hash of a path of the store, so the place below `/usr/lib` is never longer than the
  path of the store it replaces.
- `PackagePlace` is the directory of a package, and `PackagePlaces` maps every path of the store to
  its place in the hierarchy.
