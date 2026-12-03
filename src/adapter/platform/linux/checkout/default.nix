{ core }:
{
  packages,
  name,
  target,
  source,
}:
let
  inherit (core) process;
  program = packages.callPackage ./program { };
  invocation = process.invocation "${program}/bin/checkout" [
    target
    source
  ];
in
process.step name invocation { }
