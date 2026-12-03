{ cymenixos, ... }:
let
  inherit (cymenixos) cost port presence;
in
port {
  adapter_cost = cost.activation;
  presence = presence.requirement;
  markers = [ cymenixos.authority.machine_marker ];
  reception.structure = cymenixos.security.structures.authentication.work;
}
