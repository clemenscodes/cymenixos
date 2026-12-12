{
  pkgsStatic,
  runCommand,
  binutils,
}:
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
  lvm2 =
    (pkgsStatic.lvm2.override { onlyLib = false; }).overrideAttrs
      (previous: {
        postInstall = (previous.postInstall or "") + "\nmkdir -p $lib\n";
      });
  cryptsetup = pkgsStatic.cryptsetup.overrideAttrs (previous: {
    configureFlags =
      builtins.filter (
        flag: !(lib.hasPrefix "--with-crypto_backend" flag)
      ) previous.configureFlags
      ++ [ "--with-crypto_backend=kernel" ];
  });
  gnupg = pkgsStatic.gnupg.override { enableMinimal = true; };
  program =
    name: source:
    "${
      runCommand "unlocker-${name}" { nativeBuildInputs = [ binutils ]; } ''
        install -D --mode 0755 ${source} "$out/bin/${name}"
        strip "$out/bin/${name}"
      ''
    }/bin/${name}";
in
{
  busybox = program "busybox" "${pkgsStatic.busybox}/bin/busybox";
  cryptsetup = program "cryptsetup" "${lib.getBin cryptsetup}/bin/cryptsetup";
  fido2_assertion = program "fido2-assert" "${lib.getBin libfido2}/bin/fido2-assert";
  gpg = program "gpg" "${lib.getBin gnupg}/bin/gpg";
  kexec = program "kexec" "${pkgsStatic.kexec-tools}/bin/kexec";
  lvm = program "lvm" "${lib.getBin lvm2}/bin/lvm";
}
