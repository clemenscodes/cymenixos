# The cases of sops

Every case fills or checks a value against the settings of the adapter sops, and calls its
implementation for two secrets, one of root and one of an account, and compares the steps of the
decryption, their predecessors and their arguments, and the programs it hands the hierarchy, with
its expectation.
