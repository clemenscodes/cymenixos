# Package manager

The port `flavors.(flavor).applications.package_manager`, an `Option`: the program with which a
person installs packages for itself, beside the programs the machine offers to everyone. It is a
role: the node of a flavor names the package manager of every user, and
`preferences.(user).applications.package_manager` names that of one user.

It offers the interface of an application, `core.applications.structures.application`: the
`command` that starts the package manager, its `desktop_entry`, and the `media_types` it opens.
