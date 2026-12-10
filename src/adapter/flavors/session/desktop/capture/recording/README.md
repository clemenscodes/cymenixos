# Recording

The port `flavors.(flavor).session.desktop.capture.recording`, an `Option` of a list of adapters:
every program that records and streams the screen, side by side, which its node selects by name in
`adapter`, such as `adapter = [ "obs" ];`, with the settings of each under `adapters.<name>`. Every
one of them requires the directories of the person,
`flavors.(flavor).applications.files.directories`, whose place `videos` receives the recordings,
like the screenshots receive theirs from the same role. The interface of each is the interface of
an application of `src/core/applications`: the `command` that starts the program, its
`desktop_entry` and the media types it opens.
