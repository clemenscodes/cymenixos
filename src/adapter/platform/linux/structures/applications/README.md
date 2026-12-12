# Applications

The applications on Linux, extending `src/core/applications`. `application` adds `desktop_entry`,
the name of the desktop entry of the application in the format of freedesktop.org, none by
default, by which the desktop and the associations of media types name it, and `window_class`, the
class of its main window, the `app_id` of Wayland or the class of X11, such as `kitty`, none by
default, by which the desktop names its windows in rules and swallowing.
`interface` is the interface of every role of a person that offers an application, such as the
terminal or a browser, with the `application` in its field of that name, so the associations
read the application of every role the same way. `tool_interface` adds `default` to it, false unless
the adapter states it, whether the adapter is the default one of the list of adapters its port selects, such as the default
browser of a person, which a role that needs one program of that kind reads.

`sockets` are the sockets of an application that a remote shell forwards to another machine, such
as the agent of keys or the server of a card, each a path relative to the runtime directory of the
account: `local`, the socket the application serves on its machine, such as `gnupg/S.gpg-agent`,
and `forwarding_directory`, the directory that contains one directory for every machine whose socket
reaches this one, named after that machine and containing its socket under the name of `local`, such
as `gnupg-remote/oro/S.gpg-agent`. `forwardings` are the settings of such an application: its
`origins`, the machines whose socket reaches this one, none by default, for each of which the
application prepares its directory below `forwarding_directory`.
