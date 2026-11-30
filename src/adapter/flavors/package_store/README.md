# Package store

The port `flavors.(flavor).package_store`: the store of packages and its daemon. It names no
account: who uses the daemon and who administers it, which equals the authority of the machine,
are the grants `package_store.use` and `package_store.administer` of the authorization. Its
`substituters` supply packages ready made, and
the daemon accepts the signatures of its `public_keys`.
