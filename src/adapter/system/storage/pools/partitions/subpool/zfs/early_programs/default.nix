{ pkgsStatic, early_program }:
let
  inherit (pkgsStatic) buildPackages;
  zfs = pkgsStatic.stdenv.mkDerivation {
    pname = "early-zfs";
    inherit (pkgsStatic.zfs) version src;
    nativeBuildInputs = [
      buildPackages.autoreconfHook269
      buildPackages.pkg-config
      buildPackages.perl
    ];
    buildInputs = [
      pkgsStatic.libtirpc
      pkgsStatic.libuuid
      pkgsStatic.openssl
      pkgsStatic.util-linuxMinimal
      pkgsStatic.zlib
    ];
    configureFlags = [
      "--with-config=user"
      "--with-tirpc=1"
      "--disable-pam"
      "--disable-systemd"
      "--disable-sysvinit"
      "--disable-pyzfs"
      "--disable-shared"
      "--enable-static"
      "--with-udevdir=$(out)/lib/udev"
      "--with-mounthelperdir=$(out)/bin"
      "--sysconfdir=/etc"
      "--localstatedir=/var"
    ];
    buildFlags = [
      "zpool"
      "zfs"
    ];
    enableParallelBuilding = true;
    installPhase = ''
      install -D --mode 0755 zpool "$out/bin/zpool"
      install -D --mode 0755 zfs "$out/bin/zfs"
    '';
  };
in
{
  zpool = early_program "zpool" "${zfs}/bin/zpool";
  zfs = early_program "zfs" "${zfs}/bin/zfs";
}
