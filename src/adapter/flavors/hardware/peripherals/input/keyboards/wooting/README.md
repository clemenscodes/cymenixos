# Wooting

The adapter `wooting` of the port `flavors.(flavor).hardware.peripherals.input.keyboards`: the
keyboards of Wooting, which retain their profiles, their actuation and their lighting in themselves.
It offers their raw devices of HID, of the vendors `03eb` and `31e3`, in the channel `devices` as
the devices of the resource kind `keyboard_configuration`, and gives the flavor two tools that
reach them as the account a grant of `keyboard_configuration` names: Wootility, the application of
Wooting that changes every setting, and `wootswitch`, which lists the profiles and switches to one
by its number or its name without Wootility, such as from a binding of the compositor.

Wootility is the AppImage of Wooting itself, fetched by its hash from the server of Wooting and
unpacked while it builds, as `wootility` states: the squash file system behind the runtime of the
AppImage, whose offset the header of the runtime names, below `lib/wootility`, without the runtime,
without the libraries the AppImage bundles below `usr` and without a sandbox of its own, with a
program `wootility` that starts it for Wayland and its desktop entry and icon. Nothing of it is
patched: the machine follows the Filesystem Hierarchy Standard, so the loader of `/lib64` starts
it, it finds the libraries it ships through `$ORIGIN`, and every other library it needs below
`/usr/lib`, where the adapter writes them as programs of the root and the cache of the loader
names them: GLib, GTK 3, Pango, Cairo, ATK and AT-SPI, NSS and NSPR, D-Bus, CUPS, ALSA, libudev of
eudev, Expat, libgbm, libxkbcommon, the libraries of X11 it links and `libgcc_s`.

Its interface states the commands of `wootswitch` for the profiles: `wootswitch list --waybar` for
the `listing`, `wootswitch switch --next` for the `forward_switch` and `wootswitch switch
--previous` for the `backward_switch`, each by its path in the store.

It is built for the interface `linux` of the system, which it states in its `kernel_interfaces`, and
offers its realization in the channels `devices` and `root` of that interface, each a list of values
in the structure of its channel.
