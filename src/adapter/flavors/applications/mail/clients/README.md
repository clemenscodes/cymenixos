# Clients

The port `flavors.(flavor).applications.mail.clients`, an `Option`: the clients of the mail of a
account, a list of adapters side by side: its node selects them by their names in `adapter`, such as
`adapter = [ "neomutt" ];`, and retains the settings of each under `adapters.<name>`, and every
adapter it selects is an instance of its own at `adapters.<name>`. Every client reads the accounts
of the mail and the theme of the appearance of its user, `flavors.(flavor).appearance.theme`, where
the flavor has one. Where the look of the clients differs from every other program of their user,
the node states the exception in its setting `appearance`, such as
`appearance.theme.palette.accent`, which every adapter lays over the theme it reads, or declines a
concern with `appearance.fonts.text = null`. A client that shows the fonts of text and
of code, such as `thunderbird`, reads `flavors.(flavor).appearance.fonts.text` and
`flavors.(flavor).appearance.fonts.monospace` itself. Every client reads the region of its user,
`flavors.(flavor).region`, where the flavor has one, and the setting
`region` states the exception of the region the same way, such as `region = null`,
which retains the language and the formats of every client as their programs ship them.

The interface of every client is its `application`, its command and the media types it opens, its
`key_bindings`, which the desktop reads, and in `default_selection` whether it is the default client of its user, which the setting
`default_client` names, none by default, so a role that opens mail reads the command of the default
client instead of a name of a program.

It is a role, so its node in a flavor is the value for every user, and `preferences.(user)` states
the clients of one user.
