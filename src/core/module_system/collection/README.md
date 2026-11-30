# Collection

What an adapter reads from the collection of a port it depends on. `default_interface` takes the
collection and the name of the setting of the collection that names its default entry, such as
`default_editor`, and yields the interface of that entry, or `null` where the flavor states no
collection or the setting names no entry.
