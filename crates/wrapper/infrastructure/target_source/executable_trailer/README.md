# wrapper_infrastructure_target_source_executable_trailer

The adapter of the port `target_source` that reads the program a wrapper starts from the last
line of the wrapper itself, `/proc/self/exe`: `cymenixos wrapper target <program>`, an absolute
path. The line is part of the file root owns and gave its capabilities, so no caller can choose
the program: a link or a hard link to the wrapper has the same last line, and a copy loses the
capabilities. Only the last 4160 bytes are read, and a wrapper whose last line is not this line is
an error.
