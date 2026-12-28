# Ncmpcpp

The adapter `ncmpcpp` of the port `flavors.(flavor).applications.media.music.player`:
ncmpcpp with its visualizer and its clock, and `mpc`, both clients of the default server of the
music of the account, which they find through `MPD_HOST` and `MPD_PORT`. Its file
`.config/ncmpcpp/config` is the text of `foreign_code/config` with the directory of the library the
server plays, and, where its setting `visualizer.source` names a pipe relative to the home, none by
default, such as `.config/mpd/fifo` of `mpd`, the lines of `foreign_code/visualizer` with that
pipe.

ncmpcpp edits lyrics and tags in the default editor of text of its user, which it reads through its
dependency `editors`, every editor of the port `flavors.(flavor).applications.text.editors` by its
name, through `module_system.selection`. It controls the default server among the servers of music
it reads, and an account without one has an error at the location `servers` of ncmpcpp. The placeholder
`@external_editor@` becomes the command of that editor and `@console_editor@` becomes `yes` for an
editor in a terminal and `no` for one in a window. Where the flavor and the user name no default
editor, both lines are left out, so ncmpcpp retains its own default. Its setting `editor`, `true`
by default, or `false`, declines the default editor the same way.

Everything else retains the defaults of ncmpcpp until the account states it, each setting `null`
by default. A stated setting becomes a line `<option>=<value>` after the lines above, in the order
of the names of the options of ncmpcpp. A boolean becomes `yes` or `no`, and a `duration` its whole
seconds.

| Setting | Option of ncmpcpp |
|---|---|
| `formats.header.first_line`, `formats.header.second_line` | `alternative_header_first_line_format`, `alternative_header_second_line_format` |
| `formats.song.library`, `formats.song.list`, `formats.song.status` | `song_library_format`, `song_list_format`, `song_status_format` |
| `display.browser`, `display.playlist`: `list` or `columns` | `browser_display_mode`, `playlist_display_mode`: `classic` or `columns` |
| `display.startup_screen`, such as `media_library` | `startup_screen` |
| `display.volume_level`, a boolean | `display_volume_level` |
| `current_item.prefix`, `current_item.suffix`, `current_item.inactive_column.prefix`, `current_item.inactive_column.suffix` | `current_item_prefix`, `current_item_suffix`, `current_item_inactive_column_prefix`, `current_item_inactive_column_suffix` |
| `colors.empty_tag`, `colors.main_window` | `empty_tag_color`, `main_window_color` |
| `progress_bar.look`, `progress_bar.color`, `progress_bar.elapsed_color` | `progressbar_look`, `progressbar_color`, `progressbar_elapsed_color` |
| `status_bar.color`, `status_bar.time_color` | `statusbar_color`, `statusbar_time_color` |
| `media_library.primary_tag`, such as `album_artist` | `media_library_primary_tag` |
| `media_library.date_separation`, a boolean that splits albums by their date | `media_library_albums_split_by_date` |
| `sorting.leading_article_omission`, a boolean that sorts without a leading "the" | `ignore_leading_the` |
| `lyrics.directory` | `lyrics_directory` |
| `messages.delay`, a `duration` | `message_delay_time` |
| `server.connection_timeout`, `server.crossfade`, each a `duration` | `mpd_connection_timeout`, `mpd_crossfade_time` |
| `visualizer.kind`: `spectrum`, `wave`, `filled_wave` or `ellipse` | `visualizer_type`: `spectrum`, `wave`, `wave_filled` or `ellipse` |
 Its setting `bindings` is a list of bindings, each a `key` and the `actions` it runs one
after the other, such as `{ key = "j"; actions = [ "scroll_down" ]; }`, and becomes
`.config/ncmpcpp/bindings`, with a `def_key` for every binding in the order of the list, so a key
bound twice tries its bindings in that order. Without bindings the file is left out.

It supports the interface `linux` of the system and offers its realization in the channel `home` of
that interface.
