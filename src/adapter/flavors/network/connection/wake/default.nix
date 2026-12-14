{ cymenixos, ... }:
let
  inherit (cymenixos) packages process;
  inherit (builtins)
    attrValues
    concatMap
    concatStringsSep
    filter
    ;
  inherit (packages)
    coreutils
    ethtool
    lib
    writeShellApplication
    writeText
    ;
  wake_letters = {
    magic_packet = "g";
    unicast = "u";
    multicast = "m";
    broadcast = "b";
    address_resolution = "a";
    physical_activity = "p";
  };
  wake_program = writeShellApplication {
    name = "network-wake";
    runtimeInputs = [
      coreutils
      ethtool
    ];
    text = ''
      while [ "$#" -ge 2 ]; do
        wanted_address=$(printf '%s' "$1" | tr '[:upper:]' '[:lower:]')
        letters="$2"
        shift 2
        wake_presence=0
        for interface_path in /sys/class/net/*; do
          if [ "$(cat "$interface_path/address")" = "$wanted_address" ]; then
            interface_name=$(basename "$interface_path")
            if ! ethtool -s "$interface_name" wol "$letters"; then
              echo "network-wake: $interface_name refuses the wake $letters" >&2
            fi
            wake_presence=1
          fi
        done
        if [ "$wake_presence" -eq 0 ]; then
          echo "network-wake: no interface has the address $wanted_address" >&2
        fi
      done
    '';
  };
  interface_letters =
    interface:
    concatStringsSep "" (map (event: wake_letters.${event}) interface.wake);
  interface_arguments = interface: [
    interface.hardware_address
    (interface_letters interface)
  ];
  interface_rule =
    interface:
    let
      address = lib.toLower interface.hardware_address;
      letters = interface_letters interface;
    in
    concatStringsSep ", " [
      "ACTION==\"add\""
      "SUBSYSTEM==\"net\""
      "ATTR{address}==\"${address}\""
      "RUN+=\"${ethtool}/bin/ethtool -s $name wol ${letters}\""
    ]
    + "\n";
  wake_presence = interface: interface.wake != [ ];
  wake =
    network_interfaces:
    let
      entries =
        if network_interfaces == null then { } else network_interfaces.entries;
      waking_interfaces = filter wake_presence (attrValues entries);
      machine_wake_presence = waking_interfaces != [ ];
      wake_invocation = process.invocation "${wake_program}/bin/network-wake" (
        concatMap interface_arguments waking_interfaces
      );
      rule_file = writeText "80-network-wake.rules" (
        concatStringsSep "" (map interface_rule waking_interfaces)
      );
    in
    {
      invocations = lib.optional machine_wake_presence wake_invocation;
      rule_files = lib.optional machine_wake_presence "${rule_file}";
    };
in
cymenixos.family { inherit wake; }
