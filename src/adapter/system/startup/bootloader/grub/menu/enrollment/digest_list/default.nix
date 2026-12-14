{
  lib,
  stdenvNoCC,
  owner,
  digests,
}:
let
  inherit (lib) concatMapStrings escapeShellArg;
  digest_lines = digest: ''
    digest_bytes=$(printf '%s' ${escapeShellArg digest} | sed 's/../\\x&/g')
    owner_hex=$(printf '%s' ${owner} | tr -d -)
    owner_bytes=""
    for position in 6 4 2 0 10 8 14 12 16 18 20 22 24 26 28 30; do
      owner_bytes="$owner_bytes\\x''${owner_hex:$position:2}"
    done
    {
      printf '\x26\x16\xc4\xc1\x4c\x50\x92\x40\xac\xa9\x41\xf9\x36\x93\x43\x28'
      printf '\x4c\x00\x00\x00\x00\x00\x00\x00\x30\x00\x00\x00'
      printf '%b' "$owner_bytes"
      printf '%b' "$digest_bytes"
    } >> "$out"
  '';
in
stdenvNoCC.mkDerivation {
  name = "digests.esl";
  buildCommand = ''
    : > "$out"
    ${concatMapStrings digest_lines digests}
  '';
}
