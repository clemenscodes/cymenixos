{
  agent_names,
  coreutils,
  gnupg,
  lib,
  writeShellApplication,
}:
let
  inherit (builtins) concatStringsSep readFile;
  inherit (lib) concatMapStringsSep escapeShellArg;
  agent_words = concatMapStringsSep " " escapeShellArg agent_names;
in
writeShellApplication {
  name = "gpg-signature";
  runtimeInputs = [
    coreutils
    gnupg
  ];
  text = ''
    agent_names=(${agent_words})
  ''
  + concatStringsSep "" [
    (readFile ../../../../../security/tokens/card_windows/windows.sh)
    (readFile ./signature.sh)
  ];
}
