# Clients

The port `flavors.(flavor).applications.chat.clients`, an `Option`: the clients of chat of a person,
such as Discord beside Element, a list of adapters side by side: its node selects them by their
names in `adapter`, such as `adapter = [ "discord" ];`, and keeps the settings of each under
`adapters.<name>`, and every adapter it selects is an instance of its own at `adapters.<name>`.

It is a role, so its node in a flavor is the value for every user, and `preferences.(user)` states
the clients of one user. The interface of every client is an `application`: its command, its desktop
entry and the media types it opens, so every client opens its own links.
