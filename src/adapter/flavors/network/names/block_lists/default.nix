{ core, ... }:
let
  inherit (core.module_system)
    cost
    port
    structure
    type
    ;
  category = type.enumeration [
    "advertising"
    "fake_news"
    "gambling"
    "pornography"
    "social_media"
  ];
in
port {
  adapter_cost = cost.activation;
  markers = [ core.authority.machine_marker ];
  settings = structure "block lists" {
    categories = structure.field (type.list category) {
      default = [ "advertising" ];
    };
  };
}
