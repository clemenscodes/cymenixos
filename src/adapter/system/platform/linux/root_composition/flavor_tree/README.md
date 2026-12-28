# Flavor tree

The tree of a flavor, built from its `configuration.json`: the whole hierarchy the flavor writes,
which a person inspects before any boot with `nix build` of `flavors/<flavor>/tree` of the
generation. Every entry of the kind `directory` is a directory, every `link` and every `file` a
link to its target or its source in the store, and every `mirror` a directory with a link to every
entry of its source, so the tree contains every path of the flavor and its closure every package
those paths name. The modes, the owners of the homes and the capabilities stay in
`configuration.json` beside it, since the store retains neither. An installation or a switch makes the
tree a part of the hierarchy, as `docs/plans/FLAVOR_TREES.md` describes.
