# Comment

Refuses every comment in a Nix file, a shell script or a file of Rust outside a directory
`foreign_code`, which contains foreign code that keeps the comments of its owner. The program
`comment_search.py` parses every file with the grammar of its language through tree-sitter, so it
finds a comment wherever the syntax places one, at the end of a line of code or inside a block,
and never mistakes a `#` or a `//` inside a string for one. A line of an indented string of Nix
that begins with `#` is refused as well, since such a string is a script or a file of the tree. A
shebang on the first line of a file is no comment. Before it reads the tree, the gate proves the
search on samples: each sample with a comment must be refused, and each sample with a `#` or a
`//` inside a string must pass. What a module is for is in the `README.md` beside it.
