# Applications

The structures that the roles below `flavors.(flavor).applications` share. `application` is the
interface of a role whose program opens files, as a concept: `command`, the command that starts
it, and `media_types`, the media types it opens, none by default. How the desktop of a system names
the application is no part of it: an adapter for Linux offers its desktop entry and the class of its
window in the channel `applications` of the interface `linux`, beside its command.

`interface` is the interface of every role of an account that offers an application, such as the
terminal or a browser, with the `application` in its field of that name, so the associations read
the application of every role the same way, and with its `aliases`, a map from the name of an alias
of the shell of the account to its command, none by default, which the shell reads.
`tool_interface` adds `default_selection` to it, false unless the
adapter states it, whether the adapter is the default one of the list of adapters its port selects,
such as the default browser of an account, which a role that needs one program of that kind reads.

`sockets` are the sockets of an application that a remote shell forwards to another machine, such
as the agent of keys or the server of a card, each a path relative to the runtime directory of the
account: `local_path`, the socket the application serves on its machine, such as `gnupg/S.gpg-agent`,
and `forwarding_directory`, the directory that contains one directory for every machine whose
socket reaches this one, named after that machine and containing its socket under the name of
`local_path`, such as `gnupg-remote/oro/S.gpg-agent`. `forwardings` are the settings of such an
application: its `origins`, the machines whose socket reaches this one, none by default, for each
of which the application prepares its directory below `forwarding_directory`.

`roles` takes the dependencies of a port that reads the roles of an account, nested by the key of
every role below `applications`, and yields every role with its `name`, the key joined by dots,
and its `path`. Every role is a port of a list of adapters, such as the browsers, and the port that
reads it receives a map from the name of every selected adapter to its interface.

`absolute_path` takes the home of an account and a path, and yields the path itself where it is
absolute, or the path below that home where it is relative, such as the file of the password of an
account of mail, which every program reads alike from every directory it starts in.
