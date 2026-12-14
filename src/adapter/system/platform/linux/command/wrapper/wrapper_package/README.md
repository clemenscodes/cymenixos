# Wrapper package

The package `cymenixos` whose program wraps the program `cymenixos` of the `program` it receives
with `makeBinaryWrapper`: it appends the `search_path` to `PATH` and sets every variable of the
`variable_flags`, so the command finds its tools and its settings wherever it runs.
