# Installation

The part `installation` of the adapter `limine`: the program `limine-bios-installation`, which
receives a disk, the first sector and the sectors of its BIOS boot partition, as every installation
of a disk does, and the number of that partition, and writes the boot code of limine for the BIOS
with `limine bios-install`, into that partition, or into the gap before the first partition of a
disk of MBR where it receives no number.
