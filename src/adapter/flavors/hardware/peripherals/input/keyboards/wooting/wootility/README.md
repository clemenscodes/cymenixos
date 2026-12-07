# Wootility

The package of Wootility for the adapter `wooting`: the AppImage of Wooting, version 5.4.2, fetched
by its hash from the server of Wooting. Its build reads the offset of the squash file system from
the header of the runtime of the AppImage, the end of its table of sections, unpacks the file
system below `lib/wootility` without the runtime `AppRun` and without the libraries below `usr`,
and places the program `wootility`, a wrapper of `makeWrapper` that starts it with
`--ozone-platform-hint=auto`, its desktop entry, which starts that program, and its icon. It
patches no binary and runs no fixup.
