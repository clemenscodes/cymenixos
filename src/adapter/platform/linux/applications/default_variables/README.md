# The default variables

The variables of a session that name the program of the default entry of a role. An adapter of an
editor or a browser calls it with the name of the placeholder of its port, `editor` or `browser`,
the name of its variable, such as `EDITOR` or `BROWSER`, the settings of its collection, the names
of the entries on the path of its node and its command. Where the collection names this entry in
`default_editor` or `default_browser`, the result is the variable of that name with the command,
and otherwise no variable. So the default entry of a role names itself in every session of its
user, whatever other role the person has.
