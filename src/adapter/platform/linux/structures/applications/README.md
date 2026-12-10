# Applications

The applications on Linux, extending `src/core/applications`. `application` adds `desktop_entry`,
the name of the desktop entry of the application in the format of freedesktop.org, none by
default, by which the desktop and the associations of media types name it.
`interface` is the interface of every role of a person that offers an application, such as the
terminal or a browser, with the `application` in its field of that name, so the associations
read the application of every role the same way. `tool_interface` adds `default` to it, false unless
the adapter states it, whether the adapter is the default one of the list of adapters its port selects, such as the default
browser of a person, which a role that needs one program of that kind reads.
