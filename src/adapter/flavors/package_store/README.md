# Package store

The port `flavors.(flavor).package_store`: the store of packages and its daemon. It names no
account: who uses the daemon and who administers it, which equals the authority of the machine,
are the grants `package_store.use` and `package_store.administer` of the authorization.

Its `caches` supply packages ready made, and the daemon accepts the signatures of its
`public_keys`. Both are empty by default, so the adapter retains the caches its tool has by default,
and a declared list replaces them, so a machine that adds a cache of its own names the public cache
of its tool beside it.
Its `signatures` are `true` by default, so the store refuses a path nobody signed, or `false`.

Its `build` states the `cores` a single build uses, 0 by default for every core, the `jobs` the
store runs at once, as many as the machine has processors where it states none, its `sandbox`,
`isolation` by default, `relaxation`, which lets a derivation leave the sandbox where it asks to, or
`null`, no sandbox, and its `machines`, none by default: each a remote builder with its `address`, the
`systems` it builds for, the `key` of SSH that reaches it, the `jobs` it runs at once and the
`features` it offers.

Its `collection`, none by default, removes what no root names every day at the `hour` and the
`minute` of its `time`, and, where it states an `age`, a `duration`, first every generation older
than that age.
