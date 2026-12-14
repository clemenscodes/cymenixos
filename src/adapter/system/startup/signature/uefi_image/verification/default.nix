{ pkgsStatic, early_program }:
let
  inherit (pkgsStatic) lib;
  gnupg = pkgsStatic.gnupg.override { enableMinimal = true; };
in
{
  text = ''
    verified() {
      if [ ! -d /tmp/signature ]; then
        mkdir -p -m 0700 /tmp/signature
        for public_key in "$2"/*; do
          gpg --homedir /tmp/signature --batch --quiet --import "$public_key"
        done
      fi
      if ! verification_text=$(gpg --homedir /tmp/signature --batch --quiet \
        --trust-model always --verify "$1.sig" "$1" 2>&1); then
        printf 'error: verification: %s: %s\n' "$1" "$verification_text" >&2
        return 1
      fi
    }
  '';
  programs = [ (early_program "gpg" "${lib.getBin gnupg}/bin/gpg") ];
}
