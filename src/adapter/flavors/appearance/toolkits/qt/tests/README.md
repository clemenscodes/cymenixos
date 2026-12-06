# The cases of Qt

Every case calls the implementation of `qt` with or without a theme and reads its contribution to
the home of its user, the paths of its files and links and the variables of the session, and
compares the outcome with its expectation. The cases load the adapter with a `writeText` whose
file is its own text, so a case reads the settings of qt5ct and qt6ct without building a file.
