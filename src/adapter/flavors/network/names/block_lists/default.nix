{ cymenixos, ... }:
let
  inherit (cymenixos)
    authority
    cardinality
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
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ authority.machine_marker ];
  settings = structure "block lists" {
    categories = structure.field (type.list category) {
      default = [ "advertising" ];
    };
  };
}
