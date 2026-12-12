# Ncmpcpp

The adapter `ncmpcpp` of the port `flavors.(flavor).applications.media.music.player`:
ncmpcpp with its visualizer and its clock, and `mpc`, both clients of the default server of the
music of the person, which they find through `MPD_HOST` and `MPD_PORT`. Its file
`.config/ncmpcpp/config` is the text of `foreign_code/config` with the directory of the library the
server plays, and, where the server feeds a visualizer, the lines of `foreign_code/visualizer` with
its pipe.

ncmpcpp edits lyrics and tags in the default editor of text of its user, which it reads through its
dependency `editors`, every editor of the port `flavors.(flavor).applications.text.editors` by its
name, through `module_system.selection`. It controls the default server among the servers of music
it reads, and a person without one has an error at the place `servers` of ncmpcpp. The placeholder
`@external_editor@` becomes the command of that editor and `@console_editor@` becomes `yes` for an
editor in a terminal and `no` for one in a window. Where the flavor and the user name no default
editor, both lines are left out, so ncmpcpp keeps its own default. Its setting `editor`, `presence`
by default, or `absence`, declines the default editor the same way.

Everything else keeps the defaults of ncmpcpp until the person states it. Its setting `options` is
a map from an option of the configuration of ncmpcpp to its value, such as
`startup_screen = "media_library";`, and each becomes a line `<option>=<value>` after the lines
above. Its setting `bindings` is a list of bindings, each a `key` and the `actions` it runs one
after the other, such as `{ key = "j"; actions = [ "scroll_down" ]; }`, and becomes
`.config/ncmpcpp/bindings`, with a `def_key` for every binding in the order of the list, so a key
bound twice tries its bindings in that order. Without bindings the file is left out.
