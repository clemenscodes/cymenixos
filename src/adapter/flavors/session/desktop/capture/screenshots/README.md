# Screenshots

The port `flavors.(flavor).session.desktop.capture.screenshots`, an `Option` of a list of adapters:
every program that takes a picture of the screen, side by side, which its node selects by name in
`adapter`, such as `adapter = [ "grim" ];`, with the settings of each under `adapters.<name>`.
Every one of them requires the directories of the person,
`flavors.(flavor).applications.files.directories`, so a screenshot lands in the directory of the
screenshots the person names. Each of them also reads the theme of the flavor,
`flavors.(flavor).appearance.theme`, where the flavor has one.

Its settings state what a person decides about a screenshot, whatever program takes it:

- `chords`, the chord of the desktop for each capture, `area` for a part of the screen the person
  selects and `display` for every display, each the `modifiers` and the `key` of a chord of the
  desktop, or none. By default no key is bound.
- `file`, the `name` of a screenshot, a pattern of `date` such as `%s`, or none, so the program
  names it the way it does by itself, and its `format`, `png`, `jpeg` or `ppm`, `png` by default.
- `clipboard`, whether the `area` and the `display` also go to the clipboard, each
  `clipboard_presence` or `clipboard_absence`, the default.
- `appearance`, the exception of the appearance of `src/core/appearance`. Its `theme` replaces the
  colours it states in the theme of the flavor, and its `presence` set to `absence` declines that
  theme, so every program keeps its own colours. By default it states nothing.
