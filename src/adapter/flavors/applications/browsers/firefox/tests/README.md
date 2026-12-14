# The cases of firefox

Every case assembles the machine of the cases of the roles with the adapter `firefox` as the browser
`daily_browser` of the flavor, or checks its settings, and reads what alice receives: the defaults
of its settings, the refused values of a bookmark and an extension, the link of an extension below
the identifier of firefox, the files of the profile without a search and a style by default, the
directory that persists, its command, desktop entry, window class and media types, `BROWSER`, which
the default browser alone states, and the effect of the bookmarks, the name of the profile, the
language packs and the hosts of native messaging on the files and on the browser. The last cases
state a profile alice prefers and check that bob still receives the profile of the flavor, check
that firefox states no policy by default and that declared privacy, resolver, passwords, startup and
layout reach the policies, that a declared search reaches the search file of the profile, that an
engine Firefox brings refuses a second alias, that categories of tracking protection without its
activation are an error, that a declared style reaches `userContent.css` with the preference that
makes Firefox read it, that the palette of the theme reaches `userChrome.css`, that a colour of the
exception replaces the colour of the palette, that firefox without a theme writes neither, that an
absence of the theme declines both, that the text, monospace and serif fonts reach `user.js`, that
an exception replaces a size and an absence declines the fonts, that an exception of the region
replaces the language and an absence declines it, that stated dictionaries replace the dictionary
of the region, and that an exception of the region without a region is an error.

The evaluation builds nothing. The preferences of the profile, its file of bookmarks, its search,
its style and the list of the profiles are files the adapter writes from text, so a case states
every line it expects and compares the store path of that text with the source the adapter places.
The policies of the browser live inside its wrapper, so a case of the language packs compares the
derivation of the browser with the browser of another case whose language packs it replaces with
those it expects, a case of the policies finds the store path of the file of the policies it
expects in the command that builds the browser, and a host of native messaging shows as its store
path in that command.
