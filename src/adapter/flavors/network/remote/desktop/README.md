# Desktop

The port `flavors.(flavor).network.remote.desktop`, an `Option`: the desktop of the flavor for a
person who reaches it over the network. A service of the machine shows the client what the
display of the flavor shows, and acts with the input of the client in the session in front of
it, so whoever controls the client acts in every session the display shows. The port states no
setting, since the protocol, its ports and the needs of the service belong to its adapter.

The port depends on the login of its flavor, `flavors.(flavor).session.login`, whose presence
names the account of the active local session, so its adapter reaches what that account owns in
front of the display, and on the sound of every user of its flavor,
`flavors.(flavor).session.audio`, whose interface states the socket of the sound server of that
user, so its adapter reaches the sound of the account in front of the display without knowing the
adapter of the server. It also depends on every graphics device of its flavor,
`flavors.(flavor).hardware.graphics.(device)`, whose interface states the variables its drivers
give every session, so the programs its service starts reach the drivers without reading a file of
the hierarchy, and on the region of every user of its flavor, `flavors.(flavor).region`, whose
language its adapter gives its own interface. Its setting `region` is the exception of the concern
of the region, the structure of `src/core/region`: a stated field replaces that field of the
region, such as `language.code`, and a `presence` of `absence` declines the region, so the remote
desktop keeps the language its tool has by default.

An adapter declares what the identity of its service needs, as the section "Permissions" of
`docs/ARCHITECTURE.md` states it, and contributes those needs to
`flavors.(flavor).security.authorization`, where the operator acknowledges every escalation among
them.
