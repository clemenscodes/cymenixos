# Package

The package of the Epic Games Launcher: the `.deb` that Epic offers for Linux at
`launcher.epicgames.com`, its version 0.132.0, fixed by its hash. It contains the program
`EpicGamesLauncher`, the library `libEOSSDK-Linux-Shipping.so` of the Epic Online Services below
`lib/epic-games-launcher` and its desktop entry. `autoPatchelfHook` points the program at WebKitGTK
4.1, GTK 3, libsoup 3, D-Bus, X11 and the library beside it, and adds libGL, libXi and
libayatana-appindicator to its runtime path, since the program loads them with `dlopen`, libGL for
the GL path that paints its window, and no machine of CymenixOS places them below `/usr/lib`. Its
wrapper names the modules of GIO of glib-networking in `GIO_EXTRA_MODULES` for the TLS of libsoup,
the schemas of GSettings in `XDG_DATA_DIRS` and `python3` in `PATH`, which the `proton` script of
the GE-Proton the launcher downloads for the games of Windows runs through `/usr/bin/env`. The
plugins of GStreamer come from `/usr/lib/gstreamer-1.0` of the hierarchy. When Epic publishes a new version, the hash changes and the build fails until it names
the new one.
