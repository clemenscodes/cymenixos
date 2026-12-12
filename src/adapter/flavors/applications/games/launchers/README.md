# Launchers

The port `flavors.(flavor).applications.games.launchers.(launcher)`, an `Option`: every launcher of
a store of games of a person, each an entry with its adapter, side by side. It is a role, so its
node in a flavor is the value for every user and an entry of `preferences.(user)` states the
launchers of one user. The interface of every launcher is an `application`: its command, its
desktop entry and the media types it opens.

The port depends on the keyboard of the flavor, `flavors.(flavor).input.keyboard`, where the
flavor has one, so a launcher whose games read the layout of the keyboard finds the `registry` of
its layouts.
