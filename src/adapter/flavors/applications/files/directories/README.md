# Directories

The port `flavors.(flavor).applications.files.directories`, an `Option`: the directories of the home
of a person, every one of them by the kind of content it keeps and by its path relative to the home.
Its settings name the `places`, the directories every desktop offers a person, from the desktop and
the documents to the games, the music and the videos, and the `collections`, the directories that
collect one kind of content inside them or beside them, such as the screenshots, the wallpapers, the
vector graphics, the disk images, the notes, the programs of the person and the checkouts of the
sources the person works on, `.local/src`. Its `contents`, each a file or a tree of the store at a
path of the home, fill a directory where a person keeps content of the store, such as the
wallpapers.

Its interface offers `paths`, every place and every collection by its name, which another role
reads to find a directory of the person: a music server reads `paths.music`, a program that takes
screenshots `paths.screenshots`, and a desktop `paths.wallpapers`.

It receives `collections`, every directory another role of the person keeps, each by its `name` and
its `path` relative to the home, such as the flake of the machine that the package manager names as
`machine_configuration`, so a role offers a directory of its own to every other role without
knowing the adapter of the directories. A flavor without directories receives none of them.
