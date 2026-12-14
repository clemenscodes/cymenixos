# Writer

The part `writer` of the adapter `coreboot`: the program `flash-writer` with the text the adapter
writes for its machine and the tools that text calls, `cbfstool`, which changes the CBFS of an
image, `coreutils`, `cpio`, `findutils`, `gnugrep`, and `gnupg`, which signs with the key of the
signer, such as a card, through the agent of the account that writes.
