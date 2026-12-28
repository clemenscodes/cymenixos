# Tests

The cases of the run of a machine in QEMU: a report of a gate runs the program that writes it to
the console, and that program opens the console anew for every attempt. The fingerprint of the
storage of a window stays the same when only the swap or the persistence changes, and changes with
a partition, so only a change of the layout of the disk writes the disk of a window anew. The
QEMU of a gate, with and without the emulated card, has no `io_uring` among its libraries.
