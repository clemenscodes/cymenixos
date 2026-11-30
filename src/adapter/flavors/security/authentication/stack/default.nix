{ core, ... }:
let
  inherit (core.module_system) cost port presence;
in
port {
  adapter_cost = cost.activation;
  presence = presence.requirement;
  markers = [ core.authority.machine_marker ];
  reception.structure = core.security.structures.authentication.work;
}
