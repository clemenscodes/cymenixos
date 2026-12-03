# transition_application

The use cases of the transitions of a machine. A machine generation contains every flavor of the
machine, the configurations a person chooses at boot: its record `flavors.json` names them and the
default flavor, which is one of them, and every flavor generation is the directory
`flavors/<flavor>` inside it, with the records a generation has. `activate` reads the managed
entries of a flavor generation, expands every mirror into a directory and its links, replaces every
managed path completely, whatever a person changed by hand, removes every link and file the
generation no longer manages and keeps every directory, records the expanded entries as the managed
entries, realizes the accounts with identifiers that never change, together with the personal group
of every account and every group a membership names, each with its members, and marks the flavor
generation as the current generation. `boot` adds a machine generation to the profile, copies the
boot files of every flavor of every machine generation of the profile into
`<boot directory>/<machine generation>/<flavor>`, follows the plan `boot` of the default flavor of
that machine generation, such as the archive of the early files its menu loads, and then writes
the menu of the bootloader, newest
first and the default flavor first inside every machine generation, every entry titled with its
generation and its flavor, such as `cymenixos 3 of 5 gaming`, with the parameters of its record and
`init`, the activation of its flavor generation. The header and the template of the menu come from
the default flavor of the newest machine generation, so its entry is the first one and the one the
bootloader starts where nobody chooses. `switch` takes the flavor that runs now where the next
machine generation has it and the default flavor of that generation where it does not, refuses a
change that costs more than an activation, installs the boot entries, activates the flavor
generation and follows its plan `switch`. `roll_back` switches to the machine generation before the
current one, with the same choice of flavor. `rights` reads the grants the manifest of the current flavor generation records and lists the
grants of an account or the grants that reach a resource, and a machine without a current
generation is an error. `home_placement` places the generation of a home with the rights of
whoever follows it: it reads the managed entries the record `configuration.json` of the home
generation states, replaces every managed path completely, whatever the person changed by hand,
removes every link and file that the record kept in the state directory of the home names and the
home generation no longer states, keeps every directory, and then keeps the record of the home
generation in that state directory, so the next placement knows what this one managed. A home
without a kept record, such as the first one, removes nothing. `home_transition` chooses the
generation of a home an account runs, with the rights of that account, and keeps its choice in the
state directory of the home: `homes/machine_home` links the home of the machine, every generation
the account switched to is a link `homes/home-<ordinal>-link` that the package store roots,
`homes/current_home` names the link of the generation of the account that runs now, or is absent
while the home of the machine runs, as `current_home` states it, and `home`
links the generation placed last. `activate` links the home of the machine and places the current
generation, `switch` realises a generation through the package store at the next link, places it
and makes it current, and `roll_back` places the generation before the current one, or the home
of the machine after the first one, which removes `homes/current_home`; a roll back while the home
of the machine runs is an error. Every placement follows the plan `activation` of the generation.
The driven ports are `file_system`, `record_reader`,
`state_store`, `account_database`, `profile_store`, `plan_runner` and `package_store`, which
realises a generation and roots it at a link, and a `composition` names them.
The synchronizer of the transition places the entries, reads the cost of a change, follows the plan
of a switch and finds the generation before a given one in the profile. The placement of entries,
which the synchronizer and the placement of a home share, reads what is at the path of every link,
decides with the synchronization of the domain what to remove and what to place, and conducts it
through the file system.
