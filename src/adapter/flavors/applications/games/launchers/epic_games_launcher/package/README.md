# Package

The package of the Epic Games Launcher: the `.deb` that Epic offers for Linux at
`launcher.epicgames.com`, its version 0.132.0, fixed by its hash. It contains the program
`EpicGamesLauncher`, the library `libEOSSDK-Linux-Shipping.so` of the Epic Online Services below
`lib/epic-games-launcher` and its desktop entry. `autoPatchelfHook` points the program at WebKitGTK
4.1, GTK 3, libsoup 3, D-Bus, X11 and the library beside it, so it runs outside of Debian, Ubuntu
and Fedora. When Epic publishes a new version, the hash changes and the build fails until it names
the new one.
