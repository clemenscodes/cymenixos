# The cases of the family of Chromium

Every case calls the part with a distribution of a stub browser and its implementation directly,
so no case builds a browser: the name of its settings, the features of its distribution in the
command line, `BROWSER` for the default browser and none for another, the files of its extensions
and the directories that persist below the directories of its distribution, its command, its
desktop entry and its default, and the errors of an argument that names features and of a wrapper
that probes a path of NixOS, each below `adapters.<name>`.
