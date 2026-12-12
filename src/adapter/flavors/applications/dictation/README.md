# Dictation

The port `preferences.(user).applications.dictation`: the dictation of a person, which records the
speech of that person and turns it into text, transcribed on the machine, and places the text where
the person types.

Its settings leave every choice to the program until a person states one:

- `chords`, the chords of the desktop that start and end a recording, `toggle`, and that cancel
  one, `cancellation`, each a `desktop chord` of `modifiers` and a `key`; a chord left out binds
  nothing;
- `output.target`, where a transcription goes: `clipboard`, `typing`, which types it where the
  person types, or `pasting`, which places it into the clipboard and pastes it;
- `notifications`, whether a notification marks the `start` and the `stop` of a recording and
  each `transcription`;
- `transcription`, whether spoken words of `punctuation` become punctuation and whether the
  speech is translated into English, `translation`;
- `language`, the language the person speaks, such as `en`;
- `region`, the exception of the region of the person for the dictation, whose `presence`
  `absence` declines the region, so the program keeps its own language.

The port depends on the region of the person, `flavors.(flavor).region`, where the flavor has one,
and on every device of the graphics of the flavor, `flavors.(flavor).hardware.graphics`, so an
adapter transcribes with the graphics where a device offers Vulkan. It never depends on the
notification service or on a panel of the session: a panel reads the dictation, and the service
of the notifications reads every panel, so either dependency would be a cycle; the setting
`notifications` states the notifications of the dictation instead.

Its interface offers the `status`, the invocation of a program that runs until it ends and prints
the state of the dictation as one object of JSON on each line whenever the state changes, with its
`text`, its `alt`, the name of the state such as `idle`, `recording` or `transcribing`, its `class`
and its `tooltip`, the format of a custom module of Waybar, which a panel reads to show the state.
