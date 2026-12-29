{
  agent_names,
  coreutils,
  gnupg,
  lib,
  writeShellApplication,
}:
let
  inherit (builtins) readFile;
  inherit (lib) concatMapStringsSep escapeShellArg;
  agent_words = concatMapStringsSep " " escapeShellArg agent_names;
in
writeShellApplication {
  name = "gpg-signature";
  runtimeInputs = [
    coreutils
    gnupg
  ];
  text = "agent_names=(${agent_words})\n" + readFile ./signature.sh;
}
