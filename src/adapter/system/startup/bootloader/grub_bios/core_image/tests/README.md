# The cases of the core image

Every case calls the part `core_image` with a derivation that returns its attributes, for the
format of a disk and of an optical disc, and compares its name, its inputs and the command that
builds it with the expectation.
