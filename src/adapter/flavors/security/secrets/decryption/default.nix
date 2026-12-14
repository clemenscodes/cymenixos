{ cymenixos, ... }:
let
  inherit (builtins) readFile;
  inherit (cymenixos.packages) coreutils lib writeShellApplication;
  inherit (cymenixos.linux) command_assembly;
  inherit (lib) escapeShellArgs;
  program =
    { token_programs, identity_file }:
    writeShellApplication {
      name = "secret_decryption";
      runtimeInputs = [
        coreutils
        (command_assembly { })
      ];
      runtimeEnv.IDENTITY_FILE = if identity_file == null then "" else identity_file;
      text = ''
        token_programs=(${escapeShellArgs token_programs})
      ''
      + readFile ./decryption.sh;
    };
in
cymenixos.family { inherit program; }
