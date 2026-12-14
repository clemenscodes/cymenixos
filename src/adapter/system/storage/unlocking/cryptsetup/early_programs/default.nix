{ pkgsStatic, early_program }:
let
  inherit (pkgsStatic) lib;
  cryptsetup = pkgsStatic.cryptsetup.overrideAttrs (previous: {
    configureFlags =
      builtins.filter (
        flag: !(lib.hasPrefix "--with-crypto_backend" flag)
      ) previous.configureFlags
      ++ [ "--with-crypto_backend=kernel" ];
  });
in
{
  cryptsetup = early_program "cryptsetup" "${lib.getBin cryptsetup}/bin/cryptsetup";
}
