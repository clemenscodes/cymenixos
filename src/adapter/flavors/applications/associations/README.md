# Associations

The port `flavors.(flavor).applications.associations`, an `Option`: the role of a person that opens
every media type, such as the media player for a video or the browser for an address of HTTPS. It
reads the interface of every role of the person that offers an application, each an optional
dependency nested by the key of the role below `applications`: the `terminal`, the
`files.manager`, the `media.player`, the `images.viewer` and the `images.editor`, the
`text.viewer`, the `documents.viewer` and the `documents.office`, and the `package_manager`. A role
whose programs are entries side by side, the `browsers`, the `chat.clients`, the `text.editors` and
the `development.version_control.clients`, is a level of its own with its `collection` and its
`entries`. Every role offers its application in the field `application` of its interface, so the
associations read every role the same way, and `core.applications.roles` walks the nesting.

Every program claims every media type its application names: the program of a role, and every
entry of a role with entries, so every chat client opens its own links. Where several entries of
one role claim a media type, the entry the collection names as its default opens it. Its setting
`defaults` names, for a media type, the role that opens it, by the key of the role, such as
`"text/plain" = "text.editors";`, which decides a media type that several roles claim and adds one
that no role claims. A media type that several roles claim, or several entries of a role without a
default entry among them, and that `defaults` does not decide, is an error of the adapter that
names them.

The associations decide only the media types. `EDITOR` and `BROWSER` belong to the place that names
the default entry of the editors and of the browsers, so a person without associations has them as
well.
