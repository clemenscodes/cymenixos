# Xdg mime

The adapter `xdg_mime` of the port `flavors.(flavor).applications.associations`: the associations
of the XDG specification of MIME applications, which the program of
`flavors.(flavor).applications.associations.opening`, GLib and Qt read. It installs no program
that opens a link or a file: that program belongs to the opening. `.config/mimeapps.list` names, for every media type a program with a
desktop entry claims or `defaults` names, the desktop entry of the program that opens it, in the
section `Added Associations` and again in `Default Applications`, every media type once and in
the order of its name. An account whose programs name no media type has no such file. The ports of
the roles know no desktop entry: xdg_mime reads the channel `applications` of the interface `linux`
and finds the desktop entry of the application of every role by its command, and an application
that no value of the channel names there has no desktop entry.

Three cases are errors at the location `defaults.<media type>`: a media type that several roles claim,
or several adapters of one role without a default adapter among them, and that `defaults` does not
decide, which names them; a role that `defaults` names and the account does not state; and a role
that `defaults` names whose program has no desktop entry.

The associations name no variable of a session: `EDITOR` and `BROWSER` belong to the default adapter
of the editors and the browsers, which names itself.

Its program `cache_program` builds the shared MIME database and the cache of the desktop entries
of the programs of the root, which it offers as one of the `program_caches` in the channel
`root`, so every program of the machine finds the type of a file and the applications that open
it.

It supports the interface `linux` of the system, reads the channel `applications` of that interface
and offers its realization in its channels `home` and `root`.
