# Xdg mime

The adapter `xdg_mime` of the port `flavors.(flavor).applications.associations`: the associations
of the XDG specification of MIME applications, which xdg-open of `xdg-utils` in the profile of the
person, GLib and Qt read. `.config/mimeapps.list` names, for every media type a program with a
desktop entry claims or `defaults` names, the desktop entry of the program that opens it, in the
section `Added Associations` and again in `Default Applications`, every media type once and in
the order of its name. A person whose programs name no media type has no such file.

Three cases are errors at the place `defaults.<media type>`: a media type that several roles claim,
or several adapters of one role without a default adapter among them, and that `defaults` does not
decide, which names them; a role that `defaults` names and the person does not state; and a role
that `defaults` names whose program has no desktop entry.

The associations name no variable of a session: `EDITOR` and `BROWSER` belong to the default adapter
of the editors and the browsers, which names itself.
