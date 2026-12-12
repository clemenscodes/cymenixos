# Clients

The port `flavors.(flavor).applications.chat.clients`, an `Option`: the clients of chat of a person,
such as Discord beside Element, a list of adapters side by side: its node selects them by their
names in `adapter`, such as `adapter = [ "discord" ];`, and keeps the settings of each under
`adapters.<name>`, and every adapter it selects is an instance of its own at `adapters.<name>`.

It is a role, so its node in a flavor is the value for every user, and `preferences.(user)` states
the clients of one user. The interface of every client is an `application`: its command, its desktop
entry and the media types it opens, so every client opens its own links.

Every client reads the theme of the appearance of its user, `flavors.(flavor).appearance.theme`, its
region, `flavors.(flavor).region`, the notifications of its session,
`flavors.(flavor).session.desktop.notifications`, each where the flavor has it, and every panel of
its desktop, `flavors.(flavor).session.desktop.panel`, since a panel may serve the notifications as
well. The setting `appearance` is the exception of the appearance for the clients and the setting
`region` the exception of the region, none stated by default, and either declines its concern with
the `presence` `absence`, so the clients keep the look or the language of their programs. The
setting `notifications`, `presence` or `absence`, states whether a client announces its messages on
the desktop, and a client left without it keeps the behaviour of its program.

Beside the port it offers the structure `command_line` to every client built on Electron: the
`arguments` of its program and the `features` of Chromium it turns on, `activations`, and off,
`deactivations`, none by default, so every such client states its command line the same way.
