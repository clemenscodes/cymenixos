# Structure

A structure is a type with named fields. `closed` declares one that no extension changes, `open`
one that an `extension` adds fields to, and every field an extension adds has a default. A
`field` has its type, its cost and maybe its default. A value never contains a field its
structure lacks, whether the structure is open or closed. An extension that breaks a rule
records its errors in `declaration_errors`. `specification` adds a specification to a structure,
a rule over a whole value of it, such as a membership.
