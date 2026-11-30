# Adapter

An adapter implements a port and lives in the directory directly beneath it. It has settings of its
own, apart from those of its port, which a configuration states under its name in `adapters` of a
node, adds its own dependencies to those of its port, names the ports it contributes to as its
`receivers`, and has an `implementation`. The implementation receives the settings of its node, its
own settings, the settings of the collection of its port, the names of the entries on the path of
its node, the interfaces of its dependencies, the contributions its port receives and the record of
each with the path of its contributor, the manifest of its assembly and `context`, the values the
caller of the assembly hands over, and yields its interface, its contributions and its errors. A
dependency the adapter states that its port states already is an error of its declaration. An
adapter is never a value inside a setting.
