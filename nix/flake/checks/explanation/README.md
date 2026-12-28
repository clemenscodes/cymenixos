# Explanation

Runs `cymenixos explain` over the generation of `machine`, once for the whole tree and once for
every node of its reference, and refuses a generation whose reference the program cannot read. The
reference is written by the module system in Nix and read by an adapter in Rust, and
`cymenixos deploy --cold-start` reads it too, so both sides are proven against each other.
