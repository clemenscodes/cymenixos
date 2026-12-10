# Viewer

The port `flavors.(flavor).applications.documents.viewer`, a role of an account and an `Option`: the
programs that show a document, such as a PDF, a list of adapters side by side: its node selects them
by their names in `adapter`, such as `adapter = [ "zathura" ];`, and keeps the settings of each
under `adapters.<name>`, and every adapter it selects is an instance of its own at
`adapters.<name>`.

Its setting `default_viewer` names one of the adapters it selects, or none: the viewer that another
role opens a document in, such as the client of the mail. Every adapter states in the field
`default` of its interface whether it is that one, and where the node selects one adapter alone and
names none, that adapter is the default. A port that needs it reads the port as a map from the name
of every adapter to its interface and takes the default through `module_system.selection`.

The look of every viewer follows the theme of `flavors.(flavor).appearance`, except for the fields
its setting `appearance`, the exception of the appearance of `core.appearance`, states. Its
interface is a tool: the `application` of `core.applications`, with the `command` that starts it,
its `desktop_entry`, if it has one, and the `media_types` of the documents it opens, and whether it
is the default.
