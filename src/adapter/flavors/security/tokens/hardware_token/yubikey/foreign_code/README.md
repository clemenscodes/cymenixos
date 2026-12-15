# Foreign code

`scdaemon-single-reader.patch` is a patch of `scd/apdu.c` of GnuPG 2.4.9. With `disable-ccid`,
scdaemon reads `reader-port` as the number of a reader of PC/SC, but opens that reader alone only
for a number above zero; the number zero falls back to a scan of every reader. The patch keeps the
reader of any number, zero included, so a keyring of the signature of the boot files reaches
exactly one card, and cards that carry the same key race against each other.
