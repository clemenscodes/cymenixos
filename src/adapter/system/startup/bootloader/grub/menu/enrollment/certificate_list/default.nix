{
  lib,
  stdenvNoCC,
  efitools,
  list_name,
  owner,
  files,
}:
let
  inherit (lib) concatMapStrings escapeShellArg;
  entry_lines = file: ''
    cert-to-efi-sig-list -g ${owner} ${escapeShellArg file} entry.esl
    cat entry.esl >> "$out"
  '';
in
stdenvNoCC.mkDerivation {
  name = "${list_name}.esl";
  nativeBuildInputs = [ efitools ];
  buildCommand = ''
    : > "$out"
    ${concatMapStrings entry_lines files}
  '';
}
