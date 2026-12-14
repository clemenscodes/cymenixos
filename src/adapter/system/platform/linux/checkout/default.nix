{ core }:
{
  packages,
  target,
  source,
}:
let
  inherit (core) process;
  program = packages.callPackage ./program { };
in
process.invocation "${program}/bin/checkout" [
  target
  source
]
