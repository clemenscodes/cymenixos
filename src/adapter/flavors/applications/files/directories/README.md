# Directories

The port `flavors.(flavor).applications.files.directories`, an `Option`: the directories of the home
of an account, every one of them by the kind of content it retains and by its path relative to the home.
Its settings name the `locations`, the directories every desktop offers an account, from the desktop and
the documents to the games, the music and the videos, and the `collections`, the directories that
collect one kind of content inside them or beside them, such as the screenshots, the wallpapers, the
vector graphics, the disk images, the notes, the programs of the account and the checkouts of the
sources the account works on. A collection whose path is `null`, the `programs` and the `sources`
by default, names the concept alone, and its adapter gives it the path of its own layout. Its `contents`, each a file or a tree of the store at a
path of the home, fill a directory where an account retains content of the store, such as the
wallpapers.

It reads the package managers of the account, `flavors.(flavor).applications.package_manager`, as
`package_managers`, whose `collections` are directories the account retains through them. Its
interface offers `paths`, every location and every collection by its name, which another role
reads to find a directory of the account: a music server reads `paths.music`, a program that takes
screenshots `paths.screenshots`, and a desktop `paths.wallpapers`.

It receives `collections`, every directory another role of the account retains, each by its `name` and
its `path` relative to the home, such as the flake of the machine that the package manager names as
`machine_configuration`, so a role offers a directory of its own to every other role without
knowing the adapter of the directories. A flavor without directories receives none of them.
