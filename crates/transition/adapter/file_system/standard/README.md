# transition_adapter_file_system_standard

The adapter of the port `file_system` over the standard library: it reads what is at a path,
places a link through a temporary link renamed onto its path, so a link is replaced at once,
removes an entry, reads a text, copies a file once, and writes a text through a temporary file
renamed onto its path.
