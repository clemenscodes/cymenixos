# Package

The package of the Epic Games Launcher: the `.deb` that Epic offers for Linux at
`launcher.epicgames.com`, its version 0.139.0, fixed by its hash. It contains the program
`EpicGamesLauncher`, the library `libEOSSDK-Linux-Shipping.so` of the Epic Online Services below
`lib/epic-games-launcher` and its desktop entry. The program stays byte for byte as Epic built it
and finds the library beside it through its own runtime path.

A wrapper names everything else the program and the games it starts load, so the package runs
without anything of the machine below `/usr/lib`. Its `LD_LIBRARY_PATH` names the libraries of the
launcher, WebKitGTK 4.1 as `web_engine` of the platform, GTK 3, libsoup 3, GLib, GDK-Pixbuf, Cairo,
D-Bus, X11, the C++ runtime, and the dispatch of GL, `vendor_neutral_dispatch` of the platform,
libXi and libayatana-appindicator, which it loads with `dlopen`, the dispatch of GL for the GL path
that paints its window. It names as well the libraries that Wine of the GE-Proton the launcher
downloads for the games of Windows links or loads with `dlopen`: the loader of Vulkan,
`vulkan_loader` of the platform, which reads the drivers below `/usr/share/vulkan` and which the
`proton` script itself loads, GnuTLS, libgcrypt and GMP for TLS, FreeType and Fontconfig for the
fonts, the client of Wayland, libdrm, ALSA, PulseAudio, PipeWire and Opus for the sound, eudev,
libusb, PC/SC, Kerberos, CUPS, Video4Linux and the extensions of X11. The drivers of Vulkan and GL
come from the graphics of the machine. Where the argument `graphics_driver_directories` names the
directories of the driver, `LD_LIBRARY_PATH` contains them too, so the `proton` script finds the
library of DLSS beside the driver of NVIDIA. The wrapper names the modules of GIO of glib-networking in
`GIO_EXTRA_MODULES` for the TLS of libsoup, the schemas of GSettings in `XDG_DATA_DIRS`, `python3`
in `PATH`, which the `proton` script runs through `/usr/bin/env`, and, where the argument
`keyboard_registry` names one, that directory of the data of the layouts of the keyboard as the
default of `XKB_CONFIG_ROOT`, from which Wine reads the layout of the keyboard. The address of the
`.deb` names the version and the build, so a new release of Epic leaves this file and its hash as
they are, for as long as Epic offers it there.