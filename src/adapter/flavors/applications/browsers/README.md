# Browsers

The port `flavors.(flavor).applications.browsers.(browser)`, an `Option`: every browser of a
person, the program that shows the web, each an entry with its adapter, side by side, such as
Firefox for the day and Brave for work. The collection names the `default_browser`, one of the
entries or none: the browser that opens the addresses and the pages of the web of the person. The
browser this place names states its command in `BROWSER` in every session of its user, through
`default_variables` of `platform.applications`, which every adapter of a browser calls with its
entry, whether or not the person has associations.

Every browser reads the theme of the appearance of its user, `flavors.(flavor).appearance.theme`,
and the region of its user, `flavors.(flavor).region`, where the flavor has them: the mode of the
theme and the language of the region. A browser whose look differs from every other program of its
user states the exception in its setting `appearance`, such as `appearance.theme.mode`, which every
adapter lays over the theme it reads.

It is a role, so its node in a flavor is the value for every user and an entry of
`preferences.(user)` states the browsers of one user. The interface of every browser is an
`application`: its command, its desktop entry and the media types of the web it opens.
