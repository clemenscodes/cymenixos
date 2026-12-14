# The default variables

The variables of a session that name the program of the default adapter of a role. An adapter of
an editor or a browser calls it with the name of its variable, such as `EDITOR` or `BROWSER`,
whether it is the default one of the adapters its port selects, as its interface states it, and
its command. Where it is the default, the result is the variable of that name with the command,
and otherwise no variable. So the default adapter of a role names itself in every session of its
user, whatever other role the account has.
