{ cymenixos, ... }:
let
  inherit (builtins) match;
  cache_program = cymenixos.packages.callPackage ../. { };
  script = cache_program.text;
  media_pattern = "[^%]*update-mime-database \"[$]program_tree/share/mime\"[^%]*";
  desktop_pattern = "[^%]*update-desktop-database \"[$]program_tree/share/applications\"[^%]*";
in
[
  {
    name = "the cache program is the program association-cache";
    outcome = cache_program.meta.mainProgram;
    expectation = "association-cache";
  }
  {
    name = "the cache program reads the path of the environment as its first argument";
    outcome = match "[^%]*\nprogram_tree=\"[$]1\"\n[^%]*" script != null;
    expectation = true;
  }
  {
    name = "the cache program builds the database of media types and of desktop entries";
    outcome = {
      media = match media_pattern script != null;
      desktop = match desktop_pattern script != null;
    };
    expectation = {
      media = true;
      desktop = true;
    };
  }
]
