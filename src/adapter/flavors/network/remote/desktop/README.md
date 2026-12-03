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
adapter of the server.

An adapter declares what the identity of its service needs, as the section "Permissions" of
`docs/ARCHITECTURE.md` states it, and contributes those needs to
`flavors.(flavor).security.authorization`, where the operator acknowledges every escalation among
them.
