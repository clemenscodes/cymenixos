# The cases of fontconfig

Every case checks the settings of fontconfig and the contribution it yields to the hierarchy of
the base for a small node, and compares the outcome with its expectation.

No case builds a package or reads a built file. The cases about `fonts.conf` call an
implementation of fontconfig whose `writeText` hands back its text and whose `linkFarm` hands back
a line for every entry with its name and its target, so the text of `fonts.conf` is part of the
source the hierarchy receives. The other cases read the implementation the machine uses.
