{ cymenixos, ... }:
let
  inherit (cymenixos) cost port structure;
in
port {
  adapter_cost = cost.reboot;
  markers = [ cymenixos.authority.machine_marker ];
  reception.structure = cymenixos.linux.structures.services.device_work;
  interface = structure "devices interface" { };
}
