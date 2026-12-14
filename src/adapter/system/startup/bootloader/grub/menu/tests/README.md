# The cases of the menu of GRUB

Every case calls the menu of the family `grub` with a node whose boot files are mounted at `/boot/`, the
settings of the menu and the `boot_values` of the channel `boot`, and compares its settings and the
interface of its outcome with the expectation. One case asks for the entry
`Firmware setup` and expects it after the header and the default after it.
Other cases declare the depth of the fallback, leave out the firmware setup and `Restart`, and name
them anew, and compare the header with the expectation.
Further cases compare the programs of the phases of the interface in their order: the sealing of a
measured program with the program of the starts and its verification at every start and after the
sealing, the placement and the registration of the drivers of the firmware around the signature,
and the removal of the attempt of the firmware in the start; and they refuse a signature without
the port of the signature.
