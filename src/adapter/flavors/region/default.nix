{ cymenixos, ... }:
let
  inherit (cymenixos)
    cardinality
    cost
    port
    ports
    structure
    type
    ;
  inherit (cymenixos.region.structures) clock formats format_settings;
  inherit (ports.flavors) identity;
  inherit (structure) field list_field option_field;
  language_interface = structure "region language interface" {
    locale = field type.text { };
    tag = field type.text { };
    code = field type.text { };
  };
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  dependencies = {
    locale = type.option (type.adapter identity.locale);
    time_zone = type.option (type.adapter identity.time_zone);
  };
  settings = structure "region" {
    language = option_field type.text;
    formats = field format_settings { default = { }; };
    fallback_languages = list_field type.text;
    time_zone = option_field type.text;
    clock = field clock { default = { }; };
  };
  interface = structure "region interface" {
    language = field language_interface { };
    formats = field formats { };
    fallback_languages = field (type.list type.text) { };
    time_zone = field (type.option type.text) { };
    clock = field clock { };
  };
}
