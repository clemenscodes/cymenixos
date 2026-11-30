# Filling

The filling of a value states every default its type declares, deep in the value: a field left
out takes its default, and a default that is a structure is filled the same way, so
`default = { }` of a structure of settings yields every default of that structure. An
implementation receives the settings of its node, its own settings and those of its collection
filled.
