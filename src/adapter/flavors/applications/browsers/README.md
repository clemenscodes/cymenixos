# Browsers

The port `flavors.(flavor).applications.browsers`, an `Option`: the programs that show the web to a
account, such as Firefox for the day and Brave for work, a list of adapters side by side: its node
selects them by their names in `adapter`, such as `adapter = [ "firefox" ];`, and retains the settings
of each under `adapters.<name>`, and every adapter it selects is an instance of its own at
`adapters.<name>`.

Its setting `default_browser` names one of the adapters it selects, or none: the browser that opens
the addresses and the pages of the web of the account. Every adapter states in the field `default_selection` of
its interface whether it is that one, and where the node selects one adapter alone and names none,
that adapter is the default. A port that needs it reads the port as a map from the name of every
adapter to its interface and takes the default through `module_system.selection`. The default
browser states its command in `BROWSER` in every session of its user, through `default_variables` of
`platform.applications`, whether or not the account has associations.

Every browser reads the theme of the appearance of its user, `flavors.(flavor).appearance.theme`,
and the region of its user, `flavors.(flavor).region`, where the flavor has them, each as far as its
program takes them, as the README of every adapter states. The port reads no font: an adapter whose
program takes the fonts of the appearance, such as `firefox`, reads them itself. Where the look of the browsers
differs from every other program of their user, the node states the exception in its setting
`appearance`, such as `appearance.theme.mode` or `appearance.fonts.text.size`, which every adapter
lays over the concern it reads, and where their region differs, the exception in its setting
`region`, such as `region.language.tag`. A concern of `null` in an exception declines that
concern for the browsers.

It is a role, so its node in a flavor is the value for every user, and `preferences.(user)` states
the browsers of one user. The interface of every browser is a tool of `core.applications`: its
command, the media types of the web it opens and whether it is the default. An adapter for Linux
offers its desktop entry and the class of its window in the channel `applications`, beside its
command.
