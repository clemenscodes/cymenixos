# Creation guard

The guard every creation of a layer of the storage runs first, so no adapter ever destroys data:
`platform.creation_guard`, a function of the core that yields the text of a script for the name of
the program, the format it creates and the device, `$device` by default. Where the device already
contains that format, the program ends with success and changes nothing; where it contains anything
else, such as another file system, a partition table or a header of LUKS, the program refuses with
an error; it goes on only where `signature-probe` finds no signature at all. The program that runs
the guard needs `signature-probe` among its inputs, and none of them forces a tool past a
signature.
