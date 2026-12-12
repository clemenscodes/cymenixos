# Editor

The port `flavors.(flavor).applications.images.editor`: the programs with which a person edits
images, a list of adapters side by side: its node selects them by their names in `adapter`, such as
`adapter = [ "gimp" ];`, and keeps the settings of each under `adapters.<name>`, and every adapter
it selects is an instance of its own at `adapters.<name>`.

Its setting `default_editor` names one of the adapters it selects, or none: the program that opens a
media type that several of them claim. Every adapter states in the field `default` of its interface
whether it is that one, and where the node selects one adapter alone and names none, that adapter is
the default. A port that needs it reads the port as a map from the name of every adapter to its
interface and takes the default through `module_system.selection`.

Every editor reads the theme of the appearance of its user, `flavors.(flavor).appearance.theme`,
where the flavor has one. The setting `appearance` is the exception of the appearance for the
editors: every field it states replaces that of the flavor for them alone, none is stated by
default, and `appearance.theme.presence = "absence"` declines the theme, so the editors keep the
look of their programs.
