{ cymenixos, ... }:
let
  network_wake = cymenixos.tree.families."flavors/network/connection/wake";
  inherit (builtins) attrNames elem;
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
    expectation = "no profile, since udhcpc joins every wired network through DHCP";
    finding = "a profile of a wired network";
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
      client_service = {
        name = "udhcpc";
        log.name = "udhcpc";
        invocation = client_invocation dependencies.name_resolution settings.discovery.interval;
      };
    in
    {
      errors =
        optional (attrNames node.wifi.networks != [ ]) wifi_error
        ++ optional (attrNames node.ethernet.networks != [ ]) ethernet_error;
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
