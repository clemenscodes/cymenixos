# Clients

The port `flavors.(flavor).applications.development.version_control.clients`, an `Option`: the
programs that show the repositories of a person and change them through the version control, a list
of adapters side by side: its node selects them by their names in `adapter`, such as `adapter = [
"lazygit" ];`, and keeps the settings of each under `adapters.<name>`, and every adapter it selects
is an instance of its own at `adapters.<name>`. A client depends on the version control of its
flavor, so a client without one is an error, and it reads the theme, the region and the monospace
font of its user, `flavors.(flavor).appearance.theme`, `flavors.(flavor).region` and
`flavors.(flavor).appearance.fonts.monospace`, each where the flavor has one.

Its setting `default_client` names one of the adapters it selects, or none: the client another
program starts for the person, such as the manager of files. Every adapter states in the field
`default` of its interface whether it is that one, and where the node selects one adapter alone and
names none, that adapter is the default. A port that needs it reads the port as a map from the name
of every adapter to its interface and takes the default through `module_system.selection`.

The interface of every client is a tool: the `command` that starts it, its `desktop_entry`, if it
has one, the `media_types` it opens and whether it is the default. The setting `appearance` is the
exception of the appearance for the clients: every field of the theme, the cursor and the fonts it
states replaces that of the flavor for them alone, and none is stated by default. The setting
`region` is the exception of the region for the clients in the same way, such as
`region.clock.hour_cycle = "twenty_four_hour_cycle"`, or `region.presence = "absence"`, with which
every client keeps its own clock.
