# transition_application

The use cases of the transitions of a machine. `activate` synchronizes the managed links of a
generation, realizes its accounts with identifiers that never change, and marks it as the current
generation. `boot` adds a generation to the profile, copies the boot files of every generation of
the profile and writes the menu of the bootloader, newest first, every entry with the parameters
of its record and `init`, the activation of its generation. `switch` refuses a change that
costs more than an activation, installs the boot entry, activates the generation and follows its
plan `switch`. `roll_back` switches to the generation before the current one. The driven ports are
`file_system`, `record_reader`, `state_store`, `account_database`, `profile_store` and
`plan_runner`, which a `composition` names.
