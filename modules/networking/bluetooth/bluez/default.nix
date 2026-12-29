{
  pkgs,
  lib,
  ...
}: let
  pythonPath = with pkgs.python3.pkgs; [
    dbus-python
    pygobject3
    recursive-pth-loader
  ];
in
  pkgs.stdenv.mkDerivation rec {
    pname = "bluez";
    version = "5.68";

    src = pkgs.fetchurl {
      url = "mirror://kernel/linux/bluetooth/${pname}-${version}.tar.xz";
      sha256 = "0czrbwbhmplnnqid6hr0a8hkjqqdwwgq5rnfr9arlmyb8mj5wl7w";
    };

    patches = [
      (pkgs.fetchpatch {
        url = "https://git.alpinelinux.org/aports/plain/main/bluez/max-input.patch?id=32b31b484cb13009bd8081c4106e4cf064ec2f1f";
        sha256 = "sha256-SczbXtsxBkCO+izH8XOBcrJEO2f7MdtYVT3+2fCV8wU=";
      })
    ];

    buildInputs = [
      pkgs.alsa-lib
      pkgs.dbus
      pkgs.ell
      pkgs.glib
      pkgs.json_c
      pkgs.libical
      pkgs.python3
      pkgs.readline
      pkgs.udev
    ];

    nativeBuildInputs = [
      pkgs.docutils
      pkgs.pkg-config
      pkgs.python3.pkgs.wrapPython
    ];

    outputs = ["out" "dev" "test"];

    postPatch = ''
      substituteInPlace tools/hid2hci.rules \
        --replace /sbin/udevadm ${pkgs.systemdMinimal}/bin/udevadm \
        --replace "hid2hci " "$out/lib/udev/hid2hci "
      if [[ ! -f unit/test-mesh-crypto.c ]]; then echo "unit/test-mesh-crypto.c no longer exists"; false; fi
      echo 'int main() { return 77; }' > unit/test-mesh-crypto.c
    '';

    configureFlags = [
      "--localstatedir=/var"
      "--enable-library"
      "--enable-cups"
      "--enable-pie"
      "--enable-external-ell"
      "--with-dbusconfdir=${placeholder "out"}/share"
      "--with-dbussystembusdir=${placeholder "out"}/share/dbus-1/system-services"
      "--with-dbussessionbusdir=${placeholder "out"}/share/dbus-1/services"
      "--with-systemdsystemunitdir=${placeholder "out"}/etc/systemd/system"
      "--with-systemduserunitdir=${placeholder "out"}/etc/systemd/user"
      "--with-udevdir=${placeholder "out"}/lib/udev"
      "--enable-health"
      "--enable-mesh"
      "--enable-midi"
      "--enable-nfc"
      "--enable-sixaxis"
      "--enable-btpclient"
      "--enable-hid2hci"
      "--enable-logger"

      "--enable-deprecated"
    ];

    installFlags = ["statedir=$(TMPDIR)/var/lib/bluetooth"];

    makeFlags = ["rulesdir=${placeholder "out"}/lib/udev/rules.d"];

    doCheck = pkgs.stdenv.hostPlatform.isx86_64;

    postInstall =
      ''
        mkdir -p $test/{bin,test}
        cp -a test $test
        pushd $test/test
        for a in \
                simple-agent \
                test-adapter \
                test-device \
                list-devices \
                monitor-bluetooth \
                ; do
          ln -s ../test/$a $test/bin/bluez-$a
        done
        popd
        wrapPythonProgramsIn $test/test "$test/test ${toString pythonPath}"
      ''
      + ''
        mkdir $out/sbin
        ln -s ../libexec/bluetooth/bluetoothd $out/sbin/bluetoothd
        ln -s ../libexec/bluetooth/obexd $out/sbin/obexd

        mkdir $out/etc/bluetooth
        ln -s /etc/bluetooth/main.conf $out/etc/bluetooth/main.conf

        ln -s /etc/bluetooth/input.conf $out/etc/bluetooth/input.conf
        ln -s /etc/bluetooth/network.conf $out/etc/bluetooth/network.conf

        for files in `find tools/ -type f -perm -755`; do
          filename=$(basename $files)
          install -Dm755 tools/$filename $out/bin/$filename
        done
        install -Dm755 attrib/gatttool $out/bin/gatttool
      '';

    enableParallelBuilding = true;

    meta = with lib; {
      description = "Bluetooth support for Linux";
      homepage = "http://www.bluez.org/";
      license = with licenses; [gpl2 lgpl21];
      platforms = platforms.linux;
    };
  }
