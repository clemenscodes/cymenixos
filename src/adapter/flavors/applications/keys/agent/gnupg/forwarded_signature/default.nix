{
  agent_names,
  coreutils,
  gettext,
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
    gettext
    gnupg
  ];
  text = ''
    agent_names=(${agent_words})
    translation_directory=${gnupg}/share/locale
  ''
  + readFile ./signature.sh;
}
