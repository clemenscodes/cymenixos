# The cases of the search configuration

Every case calls the function of the part `search_configuration` with a record in place of the
standard environment, so that it returns the attributes of its derivation and builds nothing: the
name of the compressed file, the file that contains the configuration, the compressor in the native
build inputs, the configuration it passes through, the command that compresses it into the output,
and the three arguments the function requires.
