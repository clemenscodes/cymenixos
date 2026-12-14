# Launchers

The port `flavors.(flavor).applications.games.launchers.(launcher)`, an `Option`: every launcher of
a store of games of an account, each an entry with its adapter, side by side. It is a role, so its
node in a flavor is the value for every user and an entry of `preferences.(user)` states the
launchers of one user. The interface of every launcher is the `interface` of `core.applications`, an
`application` with its command and the media types it opens. An adapter for Linux offers its
desktop entry in the channel `applications`, beside its command.

The port depends on no port: a launcher whose games read the layout of the keyboard, such as
`epic_games_launcher`, reads the keyboard of the flavor, `flavors.(flavor).input.keyboard`, itself.
