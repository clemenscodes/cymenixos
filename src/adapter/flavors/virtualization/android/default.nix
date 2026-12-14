{ cymenixos, ... }:
let
  inherit (cymenixos)
    authority
    cardinality
    cost
    port
    ports
    structure
    type
    ;
  inherit (structure) field;
  inherit (cymenixos.region.structures) locale_exception time_zone_exception;
  inherit (ports.flavors) identity;
  optional_integer = type.option type.integer;
  size = structure "android display size" {
    width = field optional_integer { default = null; };
    height = field optional_integer { default = null; };
  };
  display = structure "android display" {
    density = field optional_integer { default = null; };
    size = field size { default = { }; };
  };
  region = structure "android region" {
    locale = field (type.option locale_exception) { default = { }; };
    time_zone = field (type.option time_zone_exception) { default = { }; };
  };
in
port {
  adapters = cardinality.list;
  adapter_cost = cost.activation;
  markers = [ authority.machine_marker ];
  dependencies = {
    locale = type.option (type.adapter identity.locale);
    time_zone = type.option (type.adapter identity.time_zone);
  };
  settings = structure "android" {
    display = field display { default = { }; };
    region = field region { default = { }; };
  };
}
