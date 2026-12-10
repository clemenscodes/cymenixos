# Viewer

The port `flavors.(flavor).applications.text.viewer`, a role of an account and an `Option`: the
programs that show a text with its syntax in the terminal, a list of adapters side by side: its node
selects them by their names in `adapter`, such as `adapter = [ "bat" ];`, and keeps the settings of
each under `adapters.<name>`, and every adapter it selects is an instance of its own at
`adapters.<name>`.

Its setting `default_viewer` names one of the adapters it selects, or none: the viewer that another
role previews a text in, such as the manager of files. Every adapter states in the field `default`
of its interface whether it is that one, and where the node selects one adapter alone and names
none, that adapter is the default. A port that needs it reads the port as a map from the name of
every adapter to its interface and takes the default through `module_system.selection`.

Their look follows the theme of `flavors.(flavor).appearance`, except for the fields its setting
`appearance`, the exception of the appearance of `core.appearance`, states. The interface of every
viewer is a tool: the `application` of `core.applications`, with the `command` that shows a file
with its syntax, the file following its arguments, its `desktop_entry`, if it has one, and the
`media_types` of the texts it shows, and whether it is the default.
