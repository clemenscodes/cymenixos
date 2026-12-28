{
  cymenixos,
  generation,
  jq,
  lib,
  stdenvNoCC,
}:
let
  inherit (lib) getExe;
in
stdenvNoCC.mkDerivation {
  name = "explanation";
  dontUnpack = true;
  nativeBuildInputs = [ jq ];
  buildPhase = ''
    explain() {
      ${getExe cymenixos} explain "$@" --generation ${generation} > explanation
      if [ ! -s explanation ]; then
        echo "error: explanation: no text for $*"
        exit 1
      fi
    }
    explain
    jq --raw-output '.[].key' ${generation}/reference.json > keys
    if [ ! -s keys ]; then
      echo "error: explanation: no node in the reference"
      exit 1
    fi
    while IFS= read -r key; do
      explain "$key"
    done < keys
  '';
  installPhase = ''
    touch "$out"
  '';
}
