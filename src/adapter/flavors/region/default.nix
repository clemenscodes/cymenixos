{ cymenixos, ... }:
let
  inherit (cymenixos)
    cardinality
    cost
    port
    structure
    type
    ;
  inherit (structure) field;
  locale = field (type.option type.text) { default = null; };
  formats = structure "region formats" {
    time = locale;
    numerals = locale;
    currency = locale;
    measurement = locale;
    paper = locale;
  };
  language_interface = structure "region language interface" {
    locale = field type.text { };
    tag = field type.text { };
  };
  formats_interface = structure "region formats interface" {
    time = field type.text { };
    numerals = field type.text { };
    currency = field type.text { };
    measurement = field type.text { };
    paper = field type.text { };
  };
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  settings = structure "region" {
    language = field type.text { };
    formats = field formats { default = { }; };
    time_zone = field (type.option type.text) { default = null; };
  };
  interface = structure "region interface" {
    language = field language_interface { };
    formats = field formats_interface { };
    time_zone = field (type.option type.text) { };
  };
}
