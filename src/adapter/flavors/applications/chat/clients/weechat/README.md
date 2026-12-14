# WeeChat

The adapter `weechat` of the port `flavors.(flavor).applications.chat.clients`: WeeChat, the client
of IRC in the terminal, in the home of its user, with the `scripts` of its settings, none by
default, such as `weechatScripts.weechat-notify-send` for the notifications through `notify-send`
or `weechatScripts.weechat-go` for the jump between buffers. Where the `session` of its settings
has a `name`, the service `weechat` runs it from the first login of its user detached in the screen
session of that name, which the user attaches with `screen -x <name>`, and its user receives
`screen` beside it; without a name nothing starts it. `.config/weechat` and `.local/share/weechat`
persist on a machine whose root is erased at every start. Its interface names `weechat` and
the links of IRC it opens.

Where its user has a region, `flavors.(flavor).region`, with the exception of its own setting
`region` laid over it, and its clock names a pattern of the time or a cycle of the hours, WeeChat
sets the format of the time of its buffers to it at every start, since it writes its own files of
configuration in `.config/weechat`. An exception that is `null` declines the region.
WeeChat shows the colors of the terminal, which the theme of the terminal of its user decides.

It supports the interface `linux` of the system and offers its realization in the channels
`applications` and `home` of that interface, its desktop entry, `weechat.desktop`, in the channel `applications`, beside its
command.
