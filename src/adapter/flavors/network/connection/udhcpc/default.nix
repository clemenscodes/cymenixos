{ cymenixos, ... }:
let
  network_wake = cymenixos.tree.families."flavors/network/connection/wake";
  inherit (builtins)
    attrNames
    attrValues
    concatStringsSep
    elem
    filter
    ;
  inherit (cymenixos)
    adapter
    error
    packages
    ports
    process
    structure
    ;
  inherit (packages)
    busybox
    lib
    writeScript
    ;
  inherit (lib) optional optionalString;
  shell = "${busybox}/bin/busybox";
  script_header = "#!${shell} sh\n";
  path_line = "export PATH=${busybox}/bin\n";
  name_text =
    name_resolution:
    if name_resolution == null then
      ''
        if [ -n "$dns" ] && [ ! -h /etc/resolv.conf ]; then
          : > /etc/resolv.conf
          for server in $dns; do
            printf 'nameserver %s\n' "$server" >> /etc/resolv.conf
          done
        fi
      ''
    else
      ''
        if [ -n "$dns" ]; then
          for server in $dns; do
            printf '%s\n' "$server"
          done | ${name_resolution.record.addition} "$interface"
        fi
      '';
  release_text =
    name_resolution:
    optionalString (name_resolution != null) ''
      ${name_resolution.record.removal} "$interface"
    '';
  lease_script =
    name_resolution:
    writeScript "udhcpc.script" (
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
      ''
      + name_text name_resolution
      + ''
          ;;
        deconfig)
          ifconfig "$interface" 0.0.0.0
      ''
      + release_text name_resolution
      + ''
          ;;
        esac
      ''
    );
  client_text =
    name_resolution: interval:
    path_line
    + ''
      client_end() {
        for client in $served; do
          kill "''${client##*=}"
        done
        exit 0
      }
      trap client_end TERM INT
      served=" "
      while true; do
        living=" "
        for client in $served; do
          if [ -d "/proc/''${client##*=}" ]; then
            living="$living$client "
          fi
        done
        served="$living"
        for interface_path in /sys/class/net/*; do
          name="''${interface_path##*/}"
          if [ "$name" = lo ] || [ -e "$interface_path/wireless" ]; then
            continue
          fi
          case "$served" in
          *" $name="*) continue ;;
          esac
          ip link set "$name" up
          udhcpc -f -i "$name" -s ${lease_script name_resolution} &
          served="$served$name=$! "
        done
        sleep ${cymenixos.process.seconds_text interval} &
        wait "$!"
      done
    '';
  client_invocation =
    name_resolution: interval:
    process.invocation shell [
      "sh"
      "-c"
      (client_text name_resolution interval)
    ];
  name_server_line = name_server: "nameserver ${name_server}";
  fixed_text =
    fixed:
    path_line
    + ''
      printf '%s\n' ${
        concatStringsSep " " (
          map (server: "'${name_server_line server}'") fixed.name_servers
        )
      } > /etc/resolv.conf
      while true; do
        for interface_path in /sys/class/net/*; do
          name="''${interface_path##*/}"
          if [ "$name" = lo ] || [ -e "$interface_path/wireless" ]; then
            continue
          fi
          ip link set "$name" up
          if ! ip -4 address show dev "$name" | grep -q "inet ${fixed.address} "; then
            ip -4 address flush dev "$name"
            ip -4 address add ${fixed.address} dev "$name"
            ip -4 route replace default via ${fixed.gateway} dev "$name"
          fi
        done
        sleep 5
      done
    '';
  fixed_invocation =
    fixed:
    process.invocation shell [
      "sh"
      "-c"
      (fixed_text fixed)
    ];
  discovery = structure "udhcpc discovery" {
    interval = structure.field duration { default.milliseconds = 5000; };
  };
  inherit (cymenixos.process.structures) duration;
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
    expectation =
      "a wired network only with a fixed address, since udhcpc joins every other wired"
      + " network through DHCP";
    finding = "a profile of a wired network without a fixed address";
  };
in
adapter {
  port = ports.flavors.network.connection;
  name = "udhcpc";
  kernel_interfaces = [ "linux" ];
  realizations = [
    "services"
    "root"
    "devices"
  ];
  required_realizations = [ "root" ];
  settings = structure "udhcpc" {
    discovery = structure.field discovery { default = { }; };
  };
  implementation =
    {
      node,
      settings,
      dependencies,
      ...
    }:
    let
      wake = network_wake.wake dependencies.network_interfaces;
      ethernet_presence = elem "ethernet" node.managed_device_kinds;
      fixed = cymenixos.network.wired_fixed_address node.ethernet.networks;
      client_service = {
        name = "udhcpc";
        log.name = "udhcpc";
        invocation =
          if fixed == null then
            client_invocation dependencies.name_resolution settings.discovery.interval
          else
            fixed_invocation fixed;
      };
      dynamic_networks = filter (
        network: !cymenixos.network.fixed_address_presence network
      ) (attrValues node.ethernet.networks);
    in
    {
      errors =
        optional (attrNames node.wifi.networks != [ ]) wifi_error
        ++ optional (dynamic_networks != [ ]) ethernet_error;
      interface.wired_fixed_address = fixed;
      interface.realization = {
        services = [
          {
            phases.shutdown = wake.invocations;
            services = optional ethernet_presence client_service;
          }
        ];
        root = [
          {
            phases.transition = wake.invocations;
          }
        ];
        devices = [
          {
            rules.files = wake.rule_files;
          }
        ];
      };
    };
}
