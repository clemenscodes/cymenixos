# transition_core_package

The domain of a package in the hierarchy. A package of the store is copied once into a directory
of its own below `/usr/lib`, named by its digest and its name, and every reference to a package of
its closure becomes the location of that package in the hierarchy, so nothing that runs reaches the
store.

- `Closure` is every package with its references, in an order where every package follows
  the packages it references.
- `ReferenceRewriting` replaces every reference to a package of the store with its location, padded
  with slashes to the same length, so an executable retains every offset and stays valid. It replaces
  the hash of the store path, so a name behind the hash that differs from the name of the package
  is rewritten as well, and it replaces the directory of the store before every other hash of 32
  letters and digits, a path of a build that is no package of the closure, with `/usr/lib///`, so
  no file of the hierarchy names the store, in bytes or in wide characters. Since every reference
  retains its length, `RewritingReader` rewrites a file as a stream: it rewrites every reference
  that starts before the last `reference_extent` bytes of its buffer, yields the bytes before them and
  retains those bytes for the next chunk, so a file larger than the memory of a machine is rewritten
  and hashed in chunks of one MiB.
- `PackageTree` and `PackageRecord` are the records a package is hashed as: its licenses, its name,
  its version and the tree of its content after the rewriting, with every reference to itself
  replaced by a fixed placeholder.
- `PackageDigest` is the first 160 bits of that hash in the base32 alphabet of Nix, 32 characters
  like the hash of a path of the store, so the location below `/usr/lib` is never longer than the
  path of the store it replaces.
- `PackageLocation` is the directory of a package, and `PackageLocations` maps every path of the store to
  its location in the hierarchy.
