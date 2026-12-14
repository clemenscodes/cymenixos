{
  authorized_keys,
  lib,
  makeInitrdNG,
  pkgsStatic,
  port,
  writeScript,
  writeText,
}:
let
  busybox = "${pkgsStatic.busybox}/bin/busybox";
  script_header = "#!/bin/busybox sh\n";
  lease_script = writeScript "udhcpc.script" (
    script_header
    + ''
      case "$1" in
      bound | renew)
        ifconfig "$interface" "$ip" netmask "$subnet" up
        if [ -n "$router" ]; then
          route add default gw "$router" dev "$interface"
        fi
        ;;
      esac
    ''
  );
  init_script = writeScript "init" (
    script_header
    + ''
      /bin/busybox mkdir -p /proc /sys /dev /run /tmp /root /etc/dropbear
      /bin/busybox mount -t proc proc /proc
      /bin/busybox mount -t sysfs sysfs /sys
      /bin/busybox mount -t devtmpfs devtmpfs /dev
      /bin/busybox mkdir -p /dev/pts
      /bin/busybox mount -t devpts devpts /dev/pts
      /bin/busybox --install -s /bin
      export PATH=/bin
      for interface_path in /sys/class/net/*; do
        name="''${interface_path##*/}"
        if [ "$(cat "$interface_path/type")" != 1 ] || [ -e "$interface_path/wireless" ]; then
          continue
        fi
        ip link set "$name" up
        udhcpc -i "$name" -b -s /etc/udhcpc.script
      done
      dropbear -R -s -j -k -E -p ${toString port}
      echo "rescue: ready" > /dev/console
      if ! echo "rescue: ready" > /dev/ttyS0; then
        echo "error: rescue: no serial line on ttyS0" > /dev/console
      fi
      while true; do
        setsid cttyhack sh
      done
    ''
  );
  keys = writeText "authorized_keys" (
    lib.concatStringsSep "\n" authorized_keys + "\n"
  );
  passwd = writeText "passwd" ''
    root:x:0:0:root:/root:/bin/sh
  '';
in
makeInitrdNG {
  name = "rescue-initramfs";
  compressor = "zstd";
  contents = [
    {
      source = init_script;
      target = "/init";
    }
    {
      source = busybox;
      target = "/bin/busybox";
    }
    {
      source = busybox;
      target = "/bin/sh";
    }
    {
      source = "${pkgsStatic.dropbear}/bin/dropbear";
      target = "/bin/dropbear";
    }
    {
      source = lease_script;
      target = "/etc/udhcpc.script";
    }
    {
      source = keys;
      target = "/root/.ssh/authorized_keys";
    }
    {
      source = passwd;
      target = "/etc/passwd";
    }
  ];
}
