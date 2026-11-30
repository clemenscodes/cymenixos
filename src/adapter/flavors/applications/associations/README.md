# Associations

The port `flavors.(flavor).applications.associations`, an `Option`: the role of a person that opens
every media type, such as the media player for a video or the browser for an address of HTTPS. It
reads the interface of an application of every role of the person that offers one, each an
optional dependency named by the key of the role below `applications`: the `terminal`, the
`files.manager`, the `media.player`, the `images.viewer` and the `images.editor`, the
`text.viewer`, the `documents.viewer` and the `documents.office`, and the `package_manager`. Of a
role whose programs are entries side by side, the `browsers`, the `chat.clients`, the
`text.editors` and the `development.version_control.clients`, it reads the collection at the key of
the role and every entry at the key with its placeholder, such as `browsers.(browser)`.

Every program claims every media type its application names: the program of a role, and every
entry of a role with entries, so every chat client opens its own links. Where several entries of
one role claim a media type, the entry the collection names as its default opens it. Its setting
`defaults` names, for a media type, the role that opens it, by the key of the role, such as
`"text/plain" = "text.editors";`, which decides a media type that several roles claim and adds one
that no role claims. A media type that several roles claim, or several entries of a role without a
default entry among them, and that `defaults` does not decide, is an error of the adapter that
names them.

The associations name the command of the default entry of two roles in every session of the
person, the one place that states them: the `default_editor` of the `text.editors` in `EDITOR` and
the `default_browser` of the `browsers` in `BROWSER`, where the collection names one.
