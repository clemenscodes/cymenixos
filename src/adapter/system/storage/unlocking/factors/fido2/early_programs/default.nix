{ pkgsStatic, early_program }:
let
  inherit (pkgsStatic) lib;
  libcbor = pkgsStatic.libcbor.overrideAttrs (previous: {
    cmakeFlags = (previous.cmakeFlags or [ ]) ++ [
      "-DCMAKE_INTERPROCEDURAL_OPTIMIZATION=OFF"
    ];
    env = (previous.env or { }) // {
      NIX_CFLAGS_COMPILE = "-fno-lto";
    };
  });
  libfido2 =
    (pkgsStatic.libfido2.override {
      udev = pkgsStatic.libudev-zero;
      withPcsclite = false;
      inherit libcbor;
    }).overrideAttrs
      (previous: {
        cmakeFlags = previous.cmakeFlags ++ [ "-DBUILD_TESTS=OFF" ];
        postInstall = (previous.postInstall or "") + "\nmkdir -p $man\n";
        doInstallCheck = false;
      });
in
{
  assertion = early_program "fido2-assert" "${lib.getBin libfido2}/bin/fido2-assert";
}
