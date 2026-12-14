# The cases of the root composition

Every case composes the root of a flavor with `root`, from the values of the channel `root` it
offers, with a userland, the program `/init` and with or without a bootloader, and compares the
entries of the root, its errors and the invocations of its programs with its expectation. The files
of a root are store paths that nothing builds here, so the cases that count the entries read their
names alone.

The cases that read what a file of the root contains, the invocations of its programs, its records,
the profile and the program of the graphical session, load the composition with writers whose file
is its own text, with packages whose paths are plain texts and with a program of invocations that
yields its arguments as JSON, so every record and every program is a text that evaluates without a
build.
