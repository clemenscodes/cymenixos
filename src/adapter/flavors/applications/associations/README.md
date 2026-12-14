# Associations

The port `flavors.(flavor).applications.associations`, an `Option`: the role of an account that opens
every media type, such as the media player for a video or the browser for an address of HTTPS. It
reads every role of the account that offers an application, each a map from the name of every adapter
of the role to its interface, nested by the key of the role below `applications`: the `browsers`,
the `chat.clients`, the `development.version_control.clients`, the `documents.office` and the
`documents.viewer`, the `files.manager`, the `files.sharing`, the `games.launchers`, the `images.editor` and the `images.viewer`, the
`mail.clients`, the `media.player`, the `package_manager`, the `terminal`, and the `text.editors`
and the `text.viewer`. Every role offers its application in the field `application` of its
interface, so the associations read every role the same way, and `core.applications.roles` walks the
nesting.

Every program claims every media type its application names: every adapter of every role, so every
chat client opens its own links. Where several adapters of one role claim a media type, the adapter
whose interface states itself the default opens it. A role that `defaults` names opens a media type
through its default adapter. Its setting `defaults` names, for a media type, the role that opens it,
by the key of the role, such as `"text/plain" = "text.editors";`, which decides a media type that
several roles claim and adds one that no role claims. A media type that several roles claim, or
several adapters of a role without a default adapter among them, and that `defaults` does not
decide, is an error of the adapter that names them.

The program that opens a link or a file by them is the port `opening` below them,
`flavors.(flavor).applications.associations.opening`, which depends on no role, so every role may
read it.

The associations decide only the media types. `EDITOR` and `BROWSER` belong to the default adapter
of the editors and of the browsers, so an account without associations has them as well.
