# Clients

The port `flavors.(flavor).applications.chat.clients.(client)`, an `Option`: every client of chat
of a person, each an entry with its adapter, side by side, such as Discord beside Element. It is a
role, so its node in a flavor is the value for every user and an entry of `preferences.(user)`
states the clients of one user. The interface of every client is an `application`: its command,
its desktop entry and the media types it opens.
