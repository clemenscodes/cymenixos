{ packages }:
let
  inherit (packages) busybox writeScript;
  shell_header = "#!${busybox}/bin/sh\n";
  lease_script = writeScript "rescue-lease" (
    shell_header
    + ''
      case "$1" in
      bound | renew)
        ip address add "$ip/$mask" dev "$interface"
        if [ -n "$router" ]; then
          ip route add default via "$router" dev "$interface"
        fi
        ;;
      esac
    ''
  );
  network_text = ''
    for interface_path in /sys/class/net/*; do
      interface_name=$(basename "$interface_path")
      if [ "$(cat "$interface_path/type")" != 1 ]; then
        continue
      fi
      ip link set "$interface_name" up
      udhcpc -i "$interface_name" -b -s ${lease_script}
    done
  '';
  shell_text = ''
    while true; do
      setsid cttyhack sh
      echo "rescue: the shell ended and a new one starts, reboot -f restarts the machine"
    done
  '';
  accessible_program =
    access_program:
    writeScript "rescue-shell" (
      shell_header
      + ''
        export PATH=${busybox}/bin
        if ! ${access_program}; then
          echo "rescue: no access from the network, the shell is local"
          ${network_text}
        fi
        ${shell_text}
      ''
    );
in
{
  inherit accessible_program;
  program = writeScript "rescue-shell" (
    shell_header
    + ''
      export PATH=${busybox}/bin
      for interface_path in /sys/class/net/*; do
        interface_name=$(basename "$interface_path")
        if [ "$(cat "$interface_path/type")" != 1 ]; then
          continue
        fi
        ip link set "$interface_name" up
        udhcpc -i "$interface_name" -b -s ${lease_script}
      done
      while true; do
        setsid cttyhack sh
        echo "rescue: the shell ended and a new one starts, reboot -f restarts the machine"
      done
    ''
  );
}
