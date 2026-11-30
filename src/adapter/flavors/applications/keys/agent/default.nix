{ core, ... }:
let
  inherit (core.module_system)
    cost
    port
    structure
    type
    ;
  inherit (structure) field list_field;
  public_key = structure "public key" {
    file = field type.text { };
    fingerprint = field type.text { };
  };
in
port {
  adapter_cost = cost.activation;
  markers = [ core.authority.account_marker ];
  settings = structure "agent" {
    trusted_keys = list_field public_key;
  };
  interface = structure "agent interface" {
    signing_program = field type.text { };
  };
}
