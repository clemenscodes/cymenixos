# WeeChat

The adapter `weechat` of the port `flavors.(flavor).applications.chat.clients.(client)`: WeeChat,
the client of IRC in the terminal, in the home of its user, with the `scripts` of its settings, by
default the notifications through `notify-send`, the search with `grep`, the jump between buffers
with `go`, the order of the buffers with `autosort`, the hints of addresses, the input of several
lines, the monitor of highlights and the editor of a message. From the first login of its user
the service `weechat` runs it detached in the screen session `weechat-screen`, which the user
attaches with `screen -x weechat-screen`, as the service of weechat of the old tree did for its
own account. `.config/weechat` and `.local/share/weechat` persist on a machine whose root is
erased at every start. Its interface names `weechat`, its desktop entry and the links of IRC it
opens.
