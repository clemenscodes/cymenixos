{ cymenixos, ... }:
let
  inherit (builtins) attrNames;
  inherit (cymenixos)
    adapter
    contribution
    error
    packages
    ports
    process
    ;
  inherit (packages)
    busybox
    lib
    writeScript
    ;
  inherit (lib) optional;
  shell = "${busybox}/bin/busybox";
  script_header = "#!${shell} sh\n";
  path_line = "export PATH=${busybox}/bin\n";
  lease_script = writeScript "udhcpc.script" (
    script_header
    + path_line
    + ''
      case "$1" in
      bound | renew)
        ifconfig "$interface" "$ip" netmask "$subnet" up
        if [ -n "$router" ]; then
          while route del default gw 0.0.0.0 dev "$interface"; do
            :
          done
          route add default gw "$router" dev "$interface"
        fi
        if [ -n "$dns" ] && [ ! -h /etc/resolv.conf ]; then
          : > /etc/resolv.conf
          for server in $dns; do
            printf 'nameserver %s\n' "$server" >> /etc/resolv.conf
          done
        fi
        ;;
      deconfig)
        ifconfig "$interface" 0.0.0.0
        ;;
      esac
    ''
  );
  client_text = path_line + ''
    for interface_path in /sys/class/net/*; do
      name="''${interface_path##*/}"
      if [ "$name" = lo ] || [ -e "$interface_path/wireless" ]; then
        continue
      fi
      ip link set "$name" up
      udhcpc -f -i "$name" -s ${lease_script} &
    done
    wait
  '';
  client_invocation = process.invocation shell [
    "sh"
    "-c"
    client_text
  ];
  wifi_error = error.mismatch.type {
    path = [
      "wifi"
      "networks"
    ];
    expectation = "wired networks alone, which udhcpc joins";
    finding = "a wifi network";
  };
  ethernet_error = error.mismatch.type {
    path = [
      "ethernet"
      "networks"
    ];
    expectation = "no profile, since udhcpc joins every wired network through DHCP";
    finding = "a profile of a wired network";
  };
in
adapter {
  port = ports.flavors.network.connection;
  name = "udhcpc";
  receivers = [
    ports.flavors.startup.init
    ports.flavors.base.hierarchy
    ports.flavors.hardware.devices
  ];
  implementation =
    { node, dependencies, ... }:
    let
      wake = cymenixos.linux.network_wake dependencies.network_interfaces;
    in
    {
      errors =
        optional (attrNames node.wifi.networks != [ ]) wifi_error
        ++ optional (attrNames node.ethernet.networks != [ ]) ethernet_error;
      contributions = [
        (contribution ports.flavors.startup.init {
          shutdown_steps = wake.steps [ ];
          services = [
            {
              name = "udhcpc";
              log.name = "udhcpc";
              invocation = client_invocation;
            }
          ];
        })
        (contribution ports.flavors.base.hierarchy {
          steps.transition = wake.steps [ "activation" ];
        })
        (contribution ports.flavors.hardware.devices {
          rules.files = wake.rule_files;
        })
      ];
    };
}
