# Element

The adapter `element` of the port `flavors.(flavor).applications.chat.clients`: the `package` of
its settings, Element, the client of Matrix, by default, in the home of its user. It starts with
the `arguments` of the family `chromium_runtime`: the `arguments` of its `command_line`, the
`features` it turns on and off, none by default, and the arguments of the display protocol of the
desktop of its user, `flavors.(flavor).session.desktop`, where the user has one, so on Wayland it
runs as a client of Wayland and never through XWayland. Its package takes its command line as
`commandLineArgs`. `.config/Element` persists on a machine whose root is erased at every start. Its
interface names `element-desktop` and the links of Element it opens.

Where its user has a theme of the appearance, `flavors.(flavor).appearance.theme`, with the
exception of its own setting `appearance` laid over it, `.config/Element/config.json`
states a custom theme `CymenixOS` from its palette, dark or light by its mode, as the default theme,
and a dark mode adds `--force-dark-mode` to its command line. Where its user has a region,
`flavors.(flavor).region`, with the exception of its own setting `region` laid over it, the file states
the tag of its language as the default language. An exception that is `null`
declines its concern, and without a theme and a region Element receives no file and retains its own
look and language.

It supports the interface `linux` of the system and offers its realization in the channels
`applications` and `home` of that interface, its desktop entry, `element-desktop.desktop`, in the channel `applications`, beside its
command.
