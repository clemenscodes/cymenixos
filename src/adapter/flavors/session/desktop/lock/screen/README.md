# Screen

The port `flavors.(flavor).session.desktop.lock.screen`: the screen that locks the session of a
person until it authenticates again. Its interface offers the `command` that locks it, which the
desktop and the idle timer run. It reads the theme of the appearance,
`flavors.(flavor).appearance.theme`, the font of text, `flavors.(flavor).appearance.fonts.text`,
the directories of the person, `flavors.(flavor).applications.files.directories`, such as the
directory of its wallpapers, and the region, `flavors.(flavor).region`, for its clock and its date,
each where the flavor has one.

Its settings state what the screen shows, and every default is the default of the program:

- `grace`, a duration, `{ milliseconds; }`, after the lock in which an input unlocks without a
  password, none by default;
- `cursor`, `presence` by default, or `absence` to hide the cursor;
- `background.picture`, `absence` by default, which shows the background color of the palette, or
  `random_wallpaper`, which shows a wallpaper at random from the directory `wallpapers` of the
  person at every lock;
- `clock`, `date` and `keyboard_layout`, each absent by default, each with its `size` in points,
  by default the size of the font of text, and 16 without one, and the date with its `format` for
  `date`, such as `%A, %d %B %Y`, by default the date pattern of the clock of the region, and `%x`,
  the date of the locale, without one;
- `placeholder`, the text of the field for the password while it is empty: its `text` in the
  markup of Pango, which shows in italics in the foreground, and its `account_name`, `absence` by
  default, which follows the text with the name of the person in the accent. Without both, the screen shows the placeholder of its program.

Its setting `appearance` is the exception of the appearance of `src/core/appearance`, which wins
over the theme and the font of the appearance of its user where it states a field. Its setting
`region` is the exception of the region of `src/core/region`, which wins over the region of its
user where it states a field, and with its `presence` stated as `absence` the screen reads no region
at all.
