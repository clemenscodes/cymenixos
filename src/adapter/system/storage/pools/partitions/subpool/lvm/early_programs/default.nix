{ pkgsStatic, early_program }:
let
  inherit (pkgsStatic) lib;
  lvm2 =
    (pkgsStatic.lvm2.override { onlyLib = false; }).overrideAttrs
      (previous: {
        postInstall = (previous.postInstall or "") + "\nmkdir -p $lib\n";
      });
in
{
  lvm = early_program "lvm" "${lib.getBin lvm2}/bin/lvm";
}
