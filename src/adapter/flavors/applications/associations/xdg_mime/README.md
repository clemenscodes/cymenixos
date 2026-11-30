# Xdg mime

The adapter `xdg_mime` of the port `flavors.(flavor).applications.associations`: the associations
of the XDG specification of MIME applications, which xdg-open of `xdg-utils` in the profile of the
person, GLib and Qt read. `.config/mimeapps.list` names, for every media type a program with a
desktop entry claims or `defaults` names, the desktop entry of the program that opens it, in the
section `Added Associations` and again in `Default Applications`, every media type once and in
the order of its name. A person whose programs name no media type has no such file.

Three cases are errors at the place `defaults.<media type>`: a media type that several roles claim,
or several entries of one role without a default entry among them, and that `defaults` does not
decide, which names them; a role that `defaults` names and the person does not state; and a role
that `defaults` names whose program has no desktop entry.

Every session of the person names the command of the default editor of the `text.editors` in
`EDITOR` and that of the default browser of the `browsers` in `BROWSER`, where the collection of
the role names a default entry, so no editor and no browser sets them itself.
