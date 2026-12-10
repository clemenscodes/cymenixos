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
editor, both lines are left out, so ncmpcpp keeps its own default.

It keeps lyrics in `.local/share/lyrics`, opens on the media library in columns and shows a
spectrum. Its file `.config/ncmpcpp/bindings`, the text of `foreign_code/bindings`, adds the keys
of vi to move, `l` to enter and play, `h` to leave, `u` and `d` to page, `m` for the media library,
`s` for the search, `t` for the tag editor, `v` for the visualizer and `+` for the clock.
