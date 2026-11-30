# Ncmpcpp

The adapter `ncmpcpp` of the port `flavors.(flavor).applications.media.music.player`: ncmpcpp with
its visualizer and its clock, and `mpc`, both clients of the server of the music of the person,
which they find through `MPD_HOST` and `MPD_PORT`. Its file `.config/ncmpcpp/config` is the text of
`foreign_code/config` with the directory of the library the server plays, and, where the server
feeds a visualizer, the lines of `foreign_code/visualizer` with its pipe.

ncmpcpp edits lyrics and tags in the default editor of text of its user, which it reads through its
single dependency `editors`, the collection of the port
`flavors.(flavor).applications.text.editors.(editor)`: its `settings.default_editor` names the entry
of the default editor, and its `interfaces` name the interface of every editor. The placeholder
`@external_editor@` becomes the command of that editor and `@console_editor@` becomes `yes` for an
editor in a terminal and `no` for one in a window. Where the flavor and the user name no default
editor, both lines are left out, so ncmpcpp keeps its own default.

It keeps lyrics in `.local/share/lyrics`, opens on the media library in columns and shows a
spectrum. Its file `.config/ncmpcpp/bindings`, the text of `foreign_code/bindings`, adds the keys
of vi to move, `l` to enter and play, `h` to leave, `u` and `d` to page, `m` for the media library,
`s` for the search, `t` for the tag editor, `v` for the visualizer and `+` for the clock.
