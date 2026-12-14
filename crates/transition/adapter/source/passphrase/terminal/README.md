# Terminal

The adapter `terminal` of the port `PassphraseSource` of the family `transition`: it writes the
prompt to standard error, turns off the echo of the terminal with `stty -echo`, reads one line from
standard input without its line ending and turns the echo on again, so the passphrase never shows.
