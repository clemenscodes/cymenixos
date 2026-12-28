# Dictation

The port `preferences.(user).applications.dictation`: the dictation of an account, which records the
speech of that account and turns it into text, transcribed on the machine, and writes the text where
the owner types.

Its settings leave every choice to the program until an account states one:

- `chords`, the chords of the desktop that start and end a recording, `toggling`, and that cancel
  one, `cancellation`, each a `desktop chord` of `modifiers` and a `key`; a chord left out binds
  nothing;
- `output.target`, where a transcription goes: `clipboard`, `typing`, which types it where the
  account types, or `pasting`, which writes it into the clipboard and pastes it;
- `notifications`, booleans, whether a notification marks the `start` and the `stop` of a recording and
  each `transcription`;
- `transcription`, whether spoken words of `punctuation` become punctuation and whether the
  speech is translated into English, `translation`;
- `language`, the language the account speaks, such as `en`;
- `region`, the exception of the region of the account for the dictation, whose `null` declines
  the region, so the program retains its own language.

The port depends on the region of the account, `flavors.(flavor).region`, where the flavor has one.
An adapter that transcribes with the graphics, such as `voxtype`, reads every device of the graphics
of the flavor, `flavors.(flavor).hardware.graphics`, itself. The port never depends on the
notification service or on a panel of the session: a panel reads the dictation, and the service
of the notifications reads every panel, so either dependency would be a cycle; the setting
`notifications` states the notifications of the dictation instead.

Its interface offers the `status`, the invocation of a program that runs until it ends and prints
the state of the dictation as one object of JSON on each line whenever the state changes, with its
`text`, its `alt`, the name of the state such as `idle`, `recording` or `transcribing`, its `class`
and its `tooltip`, the format of a custom module of Waybar, which a panel reads to show the state,
and its `key_bindings`, which the desktop reads.
