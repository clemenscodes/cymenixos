# Screenshots

The port `flavors.(flavor).session.desktop.capture.screenshots`, an `Option` of a list of adapters:
every program that takes a picture of the screen, side by side, which its node selects by name in
`adapter`, such as `adapter = [ "grim" ];`, with the settings of each under `adapters.<name>`.
The port leaves the directories of the account optional, and a tool that saves into them, such as
`grim`, requires `flavors.(flavor).applications.files.directories` itself, so a screenshot lands in the directory of the
screenshots the account names. Each of them also reads the theme of the flavor,
`flavors.(flavor).appearance.theme`, where the flavor has one.

Its settings state what an account decides about a screenshot, whatever program takes it:

- `chords`, the chord of the desktop for each capture, `area` for a part of the screen the account
  selects and `display` for every display, each the `modifiers` and the `key` of a chord of the
  desktop, or none. By default no key is bound.
- `file`, the `name` of a screenshot, a pattern of `date` such as `%s`, or none, so the program
  names it the way it does by itself, and its `format`, `png`, `jpeg` or `ppm`, `png` by default.
- `clipboard`, whether the `area` and the `display` also go to the clipboard, each a boolean,
  `false` by default.
- `appearance`, the exception of the appearance of `src/core/appearance`. Its `theme` replaces the
  colours it states in the theme of the flavor, and the `theme` set to `null` declines that
  theme, so every program retains its own colours. By default it states nothing.

Its interface offers the `key_bindings` of its chords, which the desktop reads.
