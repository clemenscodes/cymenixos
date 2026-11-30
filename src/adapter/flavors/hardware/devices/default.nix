{ core, platform, ... }:
let
  inherit (core.module_system) cost port structure;
in
port {
  adapter_cost = cost.reboot;
  markers = [ core.authority.machine_marker ];
  reception.structure = platform.structures.services.device_work;
  interface = structure "devices interface" { };
}
