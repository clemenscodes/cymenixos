# transition_core_reference

The domain of the reference of a machine: every port and scope of its tree with its description,
the settings of its port and its collection, every adapter with its settings, its dependencies and
its receivers, and every instance of the machine with the value of every setting and whether that
value is the default or comes from the configuration. A key names a node with the names of its
entries in place of its placeholders, such as `flavors.desktop.session.shell` for
`flavors.(flavor).session.shell`, selects the instances of those names, and where no node matches
it the reference names the closest key.
