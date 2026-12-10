# Package manager

The port `flavors.(flavor).applications.package_manager`, an `Option`: the programs with which a
person installs packages for itself, beside the programs the machine offers to everyone, a list of
adapters side by side: its node selects them by their names in `adapter`, such as `adapter = [ "nix"
];`, and keeps the settings of each under `adapters.<name>`, and every adapter it selects is an
instance of its own at `adapters.<name>`.

Its setting `default_package_manager` names one of the adapters it selects, or none: the program
that opens a media type that several of them claim. Every adapter states in the field `default` of
its interface whether it is that one, and where the node selects one adapter alone and names none,
that adapter is the default. A port that needs it reads the port as a map from the name of every
adapter to its interface and takes the default through `module_system.selection`.

It is a role, so its node in a flavor is the value for every user, and `preferences.(user)` states
the package managers of one user.

It offers the interface of a tool of `platform.structures.applications`: the `command` that starts
the package manager, its `desktop_entry`, the `media_types` it opens and whether it is the default.
