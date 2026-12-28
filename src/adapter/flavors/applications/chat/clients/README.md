# Clients

The port `flavors.(flavor).applications.chat.clients`, an `Option`: the clients of chat of an account,
such as Discord beside Element, a list of adapters side by side: its node selects them by their
names in `adapter`, such as `adapter = [ "discord" ];`, and retains the settings of each under
`adapters.<name>`, and every adapter it selects is an instance of its own at `adapters.<name>`.

It is a role, so its node in a flavor is the value for every user, and `preferences.(user)` states
the clients of one user. The interface of every client is the `interface` of `core.applications`,
an `application` with its command and the media types it opens, so every client opens its own
links. An adapter for Linux offers its desktop entry in the channel `applications`, beside its
command.

The port depends on no port and states no setting. A client reads what its program takes itself:
`discord`, `element`, `irssi` and `teams_for_linux` read the theme of the appearance of their user,
`flavors.(flavor).appearance.theme`, and every client but `fractal` reads the region,
`flavors.(flavor).region`, each with the exception in its own settings `appearance` and `region`.
`teams_for_linux` alone reads the notifications of its session and every panel of its desktop, with
its own setting `notifications`.

Every client built on Electron, such as `discord`, `element` and `teams_for_linux`, states its
command line with the structure `command_line` of the family `chromium_runtime`.
