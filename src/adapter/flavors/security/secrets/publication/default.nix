{ cymenixos, ... }:
let
  inherit (builtins) readFile;
  inherit (cymenixos.packages) coreutils writeShellApplication;
  program = writeShellApplication {
    name = "secret_publication";
    runtimeInputs = [ coreutils ];
    text = readFile ./publication.sh;
  };
in
cymenixos.family { inherit program; }
